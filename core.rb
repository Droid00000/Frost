# frozen_string_literal: true

require "yaml"
require "sequel"
require "discordrb"
require "tzinfo/data"
require "unicode/emoji"
require "rufus-scheduler"
require "selenium-webdriver"

module Frost
  # Helper functions used everywhere.
  module Utilities
    # Take an integer and append an ordinal suffix at the end.
    # @param integer [Integer] An integer between 1-31 (inclusive).
    # @return [String] The stringified integer with an ordinal suffix.
    def self.ordinal(integer)
      case integer
      when 1, 21, 31
        "#{integer}st"
      when 2, 22
        "#{integer}nd"
      when 3, 23
        "#{integer}rd"
      else
        "#{integer}th"
      end
    end

    # Create a new immutable map like structure which is optimized
    #   for reading values. Internally, this uses Ruby's {Data} class.
    # @param hash [Hash<Object => Object>] The hash to build the table from.
    # @return [Data] The data class that was created from the given hash table.
    def self.table(hash)
      Data.define(*hash.keys).new(*hash.values)
    end

    # Take an integer and add a comma every 3 digits.
    # @param integer [Integer] An integer that should be comma-delimited.
    # @return [String] The stringified integer delimited by a comma every 3-digits.
    def self.delimit(integer)
      return integer.to_s if integer < 1000

      integer.to_s.tap { it.gsub!(/\B(?=(\d{3})+(?!\d))/, ",") }
    end

    # Take a string and convert it to its snake-case representation.
    # @param string [String, nil] A string that should be converted to snake-case.
    # @return [String, nil] The string that has been converted to snake-case format.
    def self.to_snake_case(string)
      string ? string.downcase.gsub(/[^a-z]+/, "_").gsub(/^_|_$/, "") : nil
    end
  end

  # A logger that periodically flushes messages to disk.
  class SimpleLogger
    LOG_MESSAGES = [] # rubocop:disable Style/MutableConstant

    # Flush logs every 15 minutes to disk.
    WORKER_THREAD = Thread.new do
      loop do
        sleep(900)

        next if (messages = LOG_MESSAGES.shift(50000)).empty?

        File.write("logs.txt", messages.join("\n") << "\n", mode: "a")
      end
    end

    def self.flush; end

    # Add a message to the array.
    def self.puts(message)
      LOG_MESSAGES << message
    end
  end

  # A mechanism for locking a resource using a specific key.
  class Locker
    # @!visibility private
    def initialize
      @hash = {}
      @lock = Mutex.new
    end

    # Similar to Mutex#synchronize except it locks using a key.
    # @param key [Object] Anything that can be used as a hash key.
    def synchronize(key, &)
      @lock.synchronize { @hash[key] ||= Mutex.new }.synchronize(&)
    end
  end

  # The configuration for the current bot.
  class Configuration
    # @return [String] the pincode for the bot owner.
    attr_reader :pincode

    # @return [Integer] the user ID of the bot owner.
    attr_reader :owner_id

    # @return [String] the authentication token of the bot.
    attr_reader :bot_token

    # @return [String] the `postgres://` URI of the database.
    attr_reader :database_uri

    # @return [ChapterInfo] the information about the cron job that will run
    #   to update the channel that shows the release date of the next chapter.
    attr_reader :chapter_info

    # @!visibility private
    def initialize
      yaml = YAML.safe_load_file("config.yml")
      @pincode = String(yaml["Discord"]["PINCODE"])
      @owner_id = Integer(yaml["Discord"]["OWNER"])
      @bot_token = String(yaml["Discord"]["TOKEN"])
      @database_uri = String(yaml["Postgres"]["URL"])
      @chapter_info = ChapterInfo.new(yaml["Chapter"]).freeze
      @database_uri.gsub!(%r{\Apostgresql://}, "postgres://")
    end

    # The configuration for the release channel cron job.
    class ChapterInfo
      # @return [Integer] the ID of the channel that displays the
      #   next chapter's release date.
      attr_reader :channel_id

      # @return [String] the URL where the {#website_css} is located at.
      attr_reader :website_url

      # @return [String] the CSS element containing the chapter's release date.
      attr_reader :website_css

      # @!visibility private
      def initialize(data)
        @website_url = String(data["LINK"])
        @channel_id = Integer(data["CHANNEL"])
        @website_css = String(data["ELEMENT"])
      end

      # Get the release channel that the configuration references.
      # @return [Channel] The release channel that the configuration references.
      def channel
        BOT.channel(@channel_id) if @channel_id
      end
    end
  end

  # The wrapper for the bot and the database.
  class Tundra
    # @return [Sequel::Database] the database for the bot.
    attr_reader :db

    # @return [Configuration] the configuration for the bot.
    attr_reader :config

    # @return [Discordrb::Bot] the discord connection for the bot.
    attr_reader :discord

    # @return [Integer, nil] UNIX of when the bot logged into Discord.
    attr_reader :ready_at

    # @return [Hash] the allowed mentions that will stop all mentions.
    attr_reader :no_mentions

    # @return [Faraday::Connection] an HTTP client for the Discord CDN.
    attr_reader :discord_cdn

    # @return [Integer] the amount of events received over the Gateway.
    attr_reader :event_counter

    # @return [Boosters::Cache] the cached resources for booster perks.
    attr_reader :boosters_cache

    # @return [Moderation::Cache] the cached resources for the RoboMod.
    attr_reader :moderation_cache

    # @return [EventRoles::Cache] the cached resources for event roles.
    attr_reader :event_roles_cache

    # @return [Celebrations::Cache] the cached resources for birthdays.
    attr_reader :celebrations_cache

    # @!visibility private
    def initialize
      @config = Configuration.new.freeze

      bot = {
        log_mode: :debug,
        ignore_bots: true,
        token: @config.bot_token,
        intents: %i[
          guilds
          guild_messages
          guild_expressions
          guild_message_content
        ]
      }

      @discord_cdn = Faraday.new(
        url: "https://cdn.discordapp.com"
      )

      # suppress all mentions in a message.
      @no_mentions = {
        allowed_mentions: {
          parse: []
        }
      }.freeze

      @discord = Discordrb::Bot.new(**bot)

      # Initialize these due to ruby IVAR shapes.
      @ready_at = nil

      @event_counter = 0

      at_exit { @discord.stop }

      @discord.raw { @event_counter += 1 }

      @discord.ready { @ready_at ||= Time.now.to_i }

      # NOTE: Due to how we store birthdays, we should always
      # treat timestamp columns as being in UTC. I haven't tested
      # what happens if I remove this, and I don't really plan on
      # finding out either.
      Sequel.default_timezone = :utc

      db = {
        pool_timeout: 300,
        max_connections: 100,
        extensions: %i[
          pg_streaming
          connection_validator
          pg_auto_parameterize
        ]
      }

      @db = Sequel.connect(@config.database_uri, **db)

      # NOTE: Because we're using postgres through NEON
      # we can only keep connections around for a total
      # of 5 minutes, since the database will scale to 0
      # after 5-minutes of inactivity.
      @db.pool.connection_validation_timeout = (60 * 4) + 45
    end

    # Cache all of the state for a specific type of resource.
    # @param type [Symbol] The type of resource that should be cached.
    def initialize_cache(type)
      case type
      when :BOOSTERS
        @boosters_cache ||= Boosters::Cache.new
      when :MODERATION
        @moderation_cache ||= Moderation::Cache.new
      when :EVENT_ROLES
        @event_roles_cache ||= EventRoles::Cache.new
      when :CELEBRATIONS
        @celebrations_cache ||= Celebrations::Cache.new
      else
        raise ArgumentError, "Unknown cache type: #{type}"
      end
    end
  end
end

BOT = Frost::Tundra.new

Rufus::Scheduler.singleton(max_work_threads: 8)

Rufus::Scheduler.singleton.stderr = Frost::SimpleLogger

Discordrb::LOGGER.streams = [Frost::SimpleLogger, $stdout]

Dir["frost/**/*.rb"].each { |file| require_relative file }

BOT.initialize_cache :BOOSTERS
BOT.initialize_cache :MODERATION
BOT.initialize_cache :EVENT_ROLES
BOT.initialize_cache :CELEBRATIONS

BOT.discord.include! AdminCommands
BOT.discord.include! ActionCommands
BOT.discord.include! BoosterCommands
BOT.discord.include! EventRoleCommands
BOT.discord.include! ModerationCommands
BOT.discord.include! CelebrationCommands

BOT.discord.run
