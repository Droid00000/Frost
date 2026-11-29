# frozen_string_literal: true

module Boosters
  # Unban a member from using booster perks.
  def self.booster_admin_unban(event)
    unless event.user.can_manage_roles?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    unless (settings = BOT.boosters_cache.fetch_guild(event.guild_id))
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
      return
    end

    user_id = event.options[:target].to_i

    unless settings.banned?(user_id)
      event.edit_response(content: REPLY.BOOSTER_ADMIN_UNBAN_NOT_BANNED)
      return
    end

    begin
      settings.delete_bans(users: [user_id])

      success = true
    rescue Sequel::ForeignKeyConstraintViolation
      success = false
    end

    if success
      event.edit_response(content: REPLY.BOOSTER_ADMIN_UNBAN_SUCCESS)
    else
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
    end
  end
end
