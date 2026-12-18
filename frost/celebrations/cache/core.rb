# frozen_string_literal: true

module Celebrations
  # Cached resources for celebrations.
  class Cache
    # @return [Sequel::Dataset]
    GUILDS = BOT.db[:birthday_settings]

    # SQL query to fuzzy search timezones matching a specific query.
    SEARCH_TIMEZONES = <<~QUERY
      WITH query_words AS MATERIALIZED (
        SELECT unnest(string_to_array(trim(?), ' ')) AS word
      )
      SELECT entry.name, entry.timezone FROM world_timezones AS entry WHERE EXISTS (
        SELECT 1 FROM query_words WHERE
          entry.search_terms % query_words.word OR entry.search_terms ILIKE '%' || query_words.word || '%'
        )
      ORDER BY (
        SELECT SUM(
          CASE WHEN entry.search_terms ~* ('(^|[[:space:]])' || query_words.word || '([[:space:]]|$)')
            THEN 1.0 + (match.similarity * 3)
          WHEN entry.search_terms ILIKE '%' || query_words.word || '%'
            THEN 0.5 + (match.similarity * 1.5)
          WHEN match.similarity > 0.2
            THEN match.similarity ELSE 0 END
        )
        FROM query_words CROSS JOIN
          LATERAL(SELECT similarity(entry.search_terms, query_words.word) AS similarity) AS match) DESC LIMIT 25;
    QUERY

    # Fetch all of the data for celebrations from the DB.
    # This method must be called before the bot connects to
    # Discord. Make sure to turn off any other bot containers.
    def initialize
      @guilds = {}
      @locker = Frost::Locker.new

      GUILDS.order(Sequel.asc(:guild_id))
            .paged_each { @guilds[it[:guild_id]] = Guild.new(it) }
    end

    # Fetch a single guild.
    # @param guild_id [Integer, Guild] The ID of the guild to fetch.
    # @return [Celebrations::Guild, nil] The guild for the given guild ID.
    def fetch_guild(guild_id)
      @guilds[guild_id.resolve_id]
    end

    # Delete a single guild.
    # @param guild_id [Integer, Guild] The ID of the guild to delete.
    # @return [Celebrations::Guild, nil] The guild for the given guild ID.
    def delete_guild(guild_id)
      guild_id = guild_id.resolve_id

      @locker.synchronize(guild_id) do
        result = GUILDS.where(guild_id:).returning(:guild_id)

        @guilds.delete(guild_id) if result.delete[0]&.[](:guild_id)
      end
    end

    # Create or update a guild.
    # @param id [Integer, Guild] The ID of the guild to create.
    # @param role [Role, Integer] The ID of the birthday role for the guild.
    # @param setup_by [User, Member, Integer] The ID of the user configuring the guild.
    # @param channel [Integer, Channel, nil] The ID of the annoucement channel for the guild.
    # @return [Symbol] Will be `:GUILD_ROW_CREATE` for an INSERT or `:GUILD_ROW_UPDATE` otherwise.
    def create_guild(id:, role:, setup_by:, channel:)
      guild_id = id.resolve_id

      options = {
        guild_id: guild_id,
        setup_at: Time.now.to_i,
        role_id: role.resolve_id,
        setup_by: setup_by.resolve_id,
        channel_id: channel&.resolve_id
      }

      old = {
        target: :guild_id,
        update: {
          role_id: Sequel[:excluded][:role_id],
          channel_id: Sequel[:excluded][:channel_id]
        }
      }

      @locker.synchronize(guild_id) do
        result = GUILDS
                 .insert_conflict(**old)
                 .insert_select(**options)

        if (cached_guild = @guilds[guild_id])
          cached_guild.tap { it.update_state(result) }
        else
          @guilds[result[:guild_id]] = Guild.new(result)
        end

        cached_guild ? :GUILD_ROW_UPDATE : :GUILD_ROW_CREATE
      end
    end
  end
end
