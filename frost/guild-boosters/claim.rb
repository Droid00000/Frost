# frozen_string_literal: true

module Boosters
  # Claim a booster role.
  def self.booster_role_claim(event)
    unless event.user.premium_since
      event.edit_response(content: REPLY.MEMBER_MISSING_BOOST)
      return
    end

    unless event.guild.bot.can_manage_roles?
      event.edit_response(content: REPLY.BOT_MISSING_PERMISSIONS)
      return
    end

    unless (settings = BOT.boosters_cache.fetch_guild(event.guild_id))
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
      return
    end

    unless (hoist_role = event.guild.role(settings.role_id))
      event.edit_response(content: REPLY.GUILD_HOIST_ROLE_DELETED)
      return
    end

    if settings.banned?(event.user.id)
      event.edit_response(content: REPLY.MEMBER_BANNED_BOOSTER_PERKS)
      return
    end

    if invalid_role_name?(event.options[:name])
      event.edit_response(content: REPLY.BOOSTER_ROLE_NAME_DISALLOWED)
      return
    end

    if (booster = settings.fetch_booster(event.user.id))
      if event.guild.role(booster.role_id)
        event.edit_response(content: REPLY.BOOSTER_ROLE_ALREADY_CLAIMED)
        return
      else
        settings.delete_booster(id: booster.id, version: booster.version)
      end
    end

    if event.guild.roles.length >= 250
      event.edit_response(content: REPLY.GUILD_MAX_ROLE_LIMIT)
      return
    end

    if hoist_role >= event.guild.current_bot.highest_role
      event.edit_response(content: REPLY.BOT_MAX_ROLE_BELOW_HOIST_ROLE)
      return
    end

    payload = {
      name: event.options[:name].gsub(/\R/, " "),
      hoisted: false,
      color: extract_color(event.options[:color]),
      mentionable: false,
      display_icon: extract_icon(event, settings),
      permissions: "0"
    }

    audit_log = "Booster Roles (ID: #{event.user.id})"

    begin
      new_role = event.guild.create_role(**payload, reason: audit_log)
    rescue Discordrb::Errors::BadRequest
      event.edit_response(content: REPLY.UKNOWN_CREATE_ERROR)
      return
    rescue Discordrb::Errors::NoPermission
      event.edit_response(content: REPLY.MISSING_PERMISSIONS)
      return
    end

    # Send the reply, since the rest usually doesn't fail.
    event.edit_response(content: REPLY.BOOSTER_ROLE_CLAIM_SUCCESSFUL)

    begin
      new_role.move(above: hoist_role, reason: audit_log)
    rescue Discordrb::Errors::NoPermission, Discordrb::Errors::BadRequest
      event.edit_response(content: REPLY.BOT_MAX_ROLE_BELOW_HOIST_ROLE)

      begin
        new_role.delete(reason: audit_log)
      rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
        nil
      end

      return
    end

    begin
      event.user.add_roles(new_role, reason: audit_log)
    rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
      event.edit_response(content: REPLY.MISSING_PERMISSIONS)

      begin
        new_role.delete(reason: audit_log)
      rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
        nil
      end

      return
    end

    begin
      settings.create_booster(
        id: event.user,
        role: new_role,
        version: event.interaction
      )
    rescue Sequel::UniqueConstraintViolation, Sequel::ForeignKeyConstraintViolation
      new_role.delete(reason: audit_log)
    end
  end
end
