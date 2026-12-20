# frozen_string_literal: true

module Celebrations
  # Birthday settings for a guild.
  class Guild
    # @return [Integer] the ID of the guild on Discord.
    attr_reader :id

    # @return [Integer] the ID of the birthday role in the guild.
    attr_reader :role_id

    # @return [Integer] the ID of the birthday announcement channel in the guild.
    attr_reader :channel_id

    # @!visibility private
    def initialize(new_state)
      update_state(new_state)
    end

    #  ####  ###   ## ######## ######## ########  ##    ##    ###    ##        ######
    #   ##   ###   ##    ##    ##       ##     ## ###   ##   ## ##   ##       ##    ##
    #   ##   ####  ##    ##    ##       ##     ## ####  ##  ##   ##  ##       ##
    #   ##   ## ## ##    ##    ######   ########  ## ## ## ##     ## ##        ######
    #   ##   ##  ####    ##    ##       ##   ##   ##  #### ######### ##             ##
    #   ##   ##   ###    ##    ##       ##    ##  ##   ### ##     ## ##       ##    ##
    #  ####  ##    ##    ##    ######## ##     ## ##    ## ##     ## ########  ######

    # @!visibility private
    def update_state(new_state)
      @id = new_state[:guild_id]
      @role_id = new_state[:role_id]
      @channel_id = new_state[:channel_id]
    end
  end

  # A user who has registered their birthdate.
  class User
    # @return [Integer] the ID of the user on Discord.
    attr_reader :id

    # @return [Sequel::Dataset]
    USERS = BOT.db[:user_birthdays]

    # @!visibility private
    def initialize(new_state)
      update_state(new_state)
    end

    # Modify the properties of the user.
    # @param pending [true, false] Whether or not the user's
    #   birthday is ongoing and should be checked when recovering
    #   from a crash or unexpected shutdown.
    def modify(pending:)
      USERS.where(user_id: @id).update(pending: pending)
    end

    # Get the birthdate of a user in the current year.
    # @return [Time] The birthdate of the user in the current year.
    #   This may point to a date that has already passed.
    def birthdate
      Time.utc(*@birthdate.to_a.tap { it[5] = Time.now.utc.year })
    end

    # Get the next occurence of the user's birthdate.
    # @return [Time] The next occurence of the user's birthdate. This
    #   should almost always point to a date in the future.
    def next_birthdate
      timestamp = birthdate

      Time.now.utc > timestamp ? (timestamp + 31_536_000) : timestamp
    end

    # Get the guilds that a user has synced themselves to.
    # @return [Array<Celebrations::Guild>] The synced guilds for the user.
    def guilds
      ids = USERS.where(user_id: @id).first&.[](:guilds)&.tap(&:uniq!)

      ids&.filter_map { BOT.celebrations_cache.fetch_guild(it) } || []
    end

    # Add a guild to a user, or remove it if it's already synced.
    # @param guild_id [Guild, Integer] The guild that should be synchronized.
    # @return [true, false, nil] Will be true if the guild was added, else false.
    def sync_guild(guild_id)
      guild_id = guild_id.resolve_id

      sync_query = Cache::SYNC_GUILD

      BOT.db.fetch(sync_query, user_id: @id, guild_id:).first&.[](:added)
    end

    # @!visibility private
    def update_state(new_state)
      @id = new_state[:user_id]
      @birthdate = new_state[:birthdate]
    end
  end
end
