# frozen_string_literal: true

module Boosters
  # Cached resources for boosters.
  class Cache
    # @return [Sequel::Dataset]
    BANS = BOT.db[:banned_boosters]

    # @return [Sequel::Dataset]
    GUILDS = BOT.db[:booster_settings]

    # @return [Sequel::Dataset]
    BOOSTERS = BOT.db[:guild_boosters]

    # @return [Hash<Integer => Boosters::Guild>]
    attr_reader :guilds

    # Fetch all of the data for guild boosters from the DB.
    # This method must be called before the bot connects to
    # Discord. Make sure to turn off any other bot containers.
    def initialize
      @guilds = {}
      @locker = Frost::Locker.new

      GUILDS.order(Sequel.asc(:guild_id))
            .paged_each { @guilds[it[:guild_id]] = Guild.new(it) }

      BOOSTERS.order(:guild_id, :user_id)
              .paged_each { @guilds[it[:guild_id]]&.push_booster(it) }

      BANS.select(:guild_id, :user_id).order(:guild_id)
          .paged_each { @guilds[it[:guild_id]]&.push_ban(it[:user_id]) }
    end

    # Fetch a single guild.
    # @param guild_id [Integer, Guild] The ID of the guild to fetch.
    # @return [Boosters::Guild, nil] The guild for the given guild ID.
    def fetch_guild(guild_id)
      @guilds[guild_id.resolve_id]
    end

    # Delete a single guild.
    # @param guild_id [Integer, Guild] The ID of the guild to delete.
    # @return [Boosters::Guild, nil] The guild for the given guild ID.
    def delete_guild(guild_id)
      guild_id = guild_id.resolve_id

      @locker.synchronize(guild_id) do
        result = GUILDS.where(guild_id:).returning(:guild_id)

        @guilds.delete(guild_id) if result.delete[0]&.[](:guild_id)
      end
    end

    # Create or update a guild.
    # @param id [Integer, Guild] The ID of the guild to create.
    # @param role [Role, Integer] The ID of the hoist role for the guild.
    # @param features [Integer] The features for the guild combined as a bitfield.
    # @param setup_by [User, Member, Integer] The ID of the user configuring the guild.
    # @return [Symbol] Will be `:GUILD_ROW_CREATE` for an INSERT or `:GUILD_ROW_UPDATE` otherwise.
    def create_guild(id:, role:, features:, setup_by:)
      guild_id = id.resolve_id

      options = {
        guild_id: guild_id,
        features: features,
        setup_at: Time.now.to_i,
        role_id: role.resolve_id,
        setup_by: setup_by.resolve_id
      }

      old = {
        target: :guild_id,
        update: {
          role_id: Sequel[:excluded][:role_id],
          features: Sequel[:excluded][:features]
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
