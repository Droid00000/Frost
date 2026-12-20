# frozen_string_literal: true

module Celebrations
  # Sync the invoking guild to the user's guilds array.
  def self.birthday_sync(event)
    unless BOT.celebrations_cache.fetch_guild(event.guild_id)
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
      return
    end

    unless (user = BOT.celebrations_cache.fetch_user(event.user))
      event.edit_response(content: REPLY.USER_BIRTHDATE_UNCONFIGURED)
      return
    end

    if user.sync_guild(event.guild_id)
      event.edit_response(content: REPLY.GUILD_SYNCED)
    else
      event.edit_response(content: REPLY.GUILD_UNSYNCED)
    end
  end
end
