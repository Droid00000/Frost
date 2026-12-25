# frozen_string_literal: true

module Moderation
  # Configure the robomod filter.
  def self.robomod_settings(event)
    unless event.user.can_administrate?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    if (settings = BOT.moderation_cache.fetch_guild(event.guild_id))
      exempt_roles_default = settings.exempt_roles.select { event.guild.role(it) }
      exempt_channels_default = settings.exempt_channels.select { event.bot.channel(it) }
      alert_channel_default = event.bot.channel(settings.channel_id) ? [settings.channel_id] : nil
    end

    event.show_modal(title: "Settings", custom_id: "robomod_settings#{event.interaction.id}") do |modal|
      modal.label(label: "Alert Channel", description: "The channel where spam alerts should be sent.") do |label|
        label.channel_select(
          max_values: 1,
          required: true,
          custom_id: "alert_channel",
          default_values: alert_channel_default,
          types: %i[
            text
            announcement
            public_thread
            private_thread
            announcement_thread
          ]
        )
      end

      modal.label(label: "Exempt Roles", description: "The roles that should be ignored by RoboMod's filters.") do |label|
        label.role_select(
          max_values: 25,
          required: false,
          custom_id: "exempt_roles",
          default_values: exempt_roles_default
        )
      end

      modal.label(label: "Exempt Channels", description: "The channels that should be ignored by RoboMod's filters.") do |label|
        label.channel_select(
          max_values: 25,
          required: false,
          custom_id: "exempt_channels",
          default_values: exempt_channels_default,
          types: %i[
            text
            voice
            stage
            announcement
            public_thread
            private_thread
            announcement_thread
          ]
        )
      end

      modal.text_display(content: "-# Psst — members with Admin or Manage Server permissions are always ignored by RoboMod's filters.")
    end
  end

  # Update the configuration for a guild.
  def self.settings_modal_submit(event)
    unless event.user.can_administrate?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    exempt_roles = event.find_component("exempt_roles")&.values
    alert_channel = event.find_component("alert_channel").values[0]
    exempt_channels = event.find_component("exempt_channels")&.values

    unless event.user.owner?
      max_role = event.user.top_role

      role = exempt_roles&.find do |role_id|
        (role = event.guild.role(role_id)) && role >= max_role
      end

      if role
        event.edit_response(
          **BOT.no_mentions,
          content: format(REPLY.CONFIGURE_EXEMPT_ROLE_TOO_HIGH, role.id)
        )

        return
      end
    end

    unless event.guild.current_bot.can_send_messages?(alert_channel)
      event.edit_response(content: REPLY.BOT_MISSING_SEND_MESSAGE_PERMISSIONS)
      return
    end

    action = BOT.moderation_cache.create_guild(
      id: event.guild_id,
      setup_by: event.user,
      channel: alert_channel,
      exempt_roles: exempt_roles,
      exempt_channels: exempt_channels
    )

    if action == :GUILD_ROW_UPDATE
      event.edit_response(content: REPLY.CONFIGURE_SUCCESS_UPDATE)
    else
      event.edit_response(content: REPLY.CONFIGURE_SUCCESS_CREATE)
    end
  end

  # Disable the robomod filter.
  def self.robomod_disable(event)
    unless event.user.can_administrate?
      event.edit_response(content: REPLY.USER_MISSING_CONFIGURE_PERMISSIONS)
      return
    end

    if BOT.moderation_cache.delete_guild(event.guild_id)
      event.edit_response(content: REPLY.DELETE_CONFIGURE_SUCCESS)
    else
      event.edit_response(content: REPLY.GUILD_UNCONFIGURED)
    end
  end
end
