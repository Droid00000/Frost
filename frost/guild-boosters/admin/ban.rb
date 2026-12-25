# frozen_string_literal: true

module Boosters
  # Ban a member from using booster perks.
  def self.booster_admin_ban(event)
    unless event.user.can_manage_roles?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    unless (settings = BOT.boosters_cache.fetch_guild(event.guild_id))
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
      return
    end

    user_id = event.options[:target].to_i

    if settings.banned?(user_id)
      event.edit_response(content: REPLY.BOOSTER_ADMIN_BAN_ALREADY_BANNED)
      return
    end

    begin
      settings.create_bans(
        users: [user_id],
        banned_by: event.user
      )

      success = true
    rescue Sequel::ForeignKeyConstraintViolation
      success = false
    end

    if success && event.options[:purge]
      booster = settings.fetch_booster(user_id)
      manage_roles = event.guild.current_bot.can_manage_roles?

      if booster && manage_roles
        role = event.guild.role(booster.role_id)
        bot_max = event.guild.current_bot.top_role

        if role && (role < event.user.top_role) && (role < bot_max)
          role.delete(
            reason: "Booster Roles (Moderator: #{event.user.id})"
          )

          settings.delete_booster(id: user_id, version: booster.version)
        end
      end
    end

    if success
      event.edit_response(content: REPLY.BOOSTER_ADMIN_BAN_SUCCESS)
    else
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
    end
  end
end
