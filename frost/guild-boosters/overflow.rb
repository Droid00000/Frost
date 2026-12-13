# frozen_string_literal: true

module Boosters
  # Checks that must occur before using an overflow menu.
  def self.booster_role_gradient_preconditions(event)
    unless event.user.premium_since
      event.respond(
        content: REPLY.MEMBER_MISSING_BOOST, ephemeral: true
      )

      return
    end

    unless event.guild_features.include?(:ENHANCED_ROLE_COLORS)
      event.respond(
        content: REPLY.GUILD_MISSING_ENHANCED_ROLE_COLORS, ephemeral: true
      )

      return
    end

    unless event.guild.bot.can_manage_roles?
      event.respond(
        content: REPLY.BOT_MISSING_PERMISSIONS, ephemeral: true
      )

      return
    end

    unless (settings = BOT.boosters_cache.fetch_guild(event.guild_id))
      event.respond(
        content: REPLY.GUILD_UNCONFIGURED, ephemeral: true
      )

      return
    end

    if settings.no_gradient?
      event.respond(
        content: REPLY.GRADIENT_ROLES_DISABLED, ephemeral: true
      )

      return
    end

    if settings.banned?(event.user.id)
      event.respond(
        content: REPLY.MEMBER_BANNED_BOOSTER_PERKS, ephemeral: true
      )

      return
    end

    booster = settings.fetch_booster(event.user.id)

    if !booster || !(role = event.guild.role(booster.role_id))
      event.respond(
        content: REPLY.BOOSTER_ROLE_NOT_FOUND, ephemeral: true
      )

      return
    end

    role
  end

  # Handle a modal for a booster role's custom gradient.
  def self.booster_role_gradient_modal(event)
    return unless (role = booster_role_gradient_preconditions(event))

    payload = {
      primary_color: event.get_component("primary").value,
      secondary_color: event.get_component("secondary").value,
      tertiary_color: nil
    }

    begin
      role.modify(**payload, reason: "Booster Roles (ID: #{event.user.id})")
    rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
      event.respond(
        content: REPLY.BOOSTER_ROLE_EDIT_BOT_MAX_ROLE_BELOW, ephemeral: true
      )

      return
    end

    event.respond(
      content: REPLY.BOOSTER_ROLE_EDIT_SUCCESSFUL, ephemeral: true
    )

    ui = event.interaction.components_tree

    ui.modify_overflow_menu_item(
      "booster_gradient_set_custom",
      label: "Edit Gradient"
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_delete_gradient_2",
      disabled: true
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_delete_gradient_1",
      disabled: false
    )

    event.interaction.message.edit(components: ui, has_components: true)
  end

  # Remove a custom or holographic gradient from a booster role.
  def self.booster_role_gradient_reset(event)
    return unless (role = booster_role_gradient_preconditions(event))

    payload = {
      primary_color: nil,
      tertiary_color: nil,
      secondary_color: nil
    }

    begin
      role.modify(**payload, reason: "Booster Roles (ID: #{event.user.id})")
    rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
      event.respond(
        content: REPLY.BOOSTER_ROLE_EDIT_BOT_MAX_ROLE_BELOW, ephemeral: true
      )

      return
    end

    event.respond(
      content: REPLY.BOOSTER_ROLE_EDIT_SUCCESSFUL, ephemeral: true
    )

    ui = event.interaction.components_tree

    ui.modify_overflow_menu_item(
      "booster_gradient_set_custom",
      label: "Apply Gradient",
      disabled: false
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_set_holographic",
      label: "Apply Gradient",
      disabled: false
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_delete_gradient_1",
      disabled: true
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_delete_gradient_2",
      disabled: true
    )

    event.interaction.message.edit(components: ui, has_components: true)
  end

  # Set the holographic gradient-preset for a booster role.
  def self.booster_role_gradient_set_holographic(event)
    return unless (role = booster_role_gradient_preconditions(event))

    payload = {
      primary_color: 11_127_295,
      tertiary_color: 16_761_760,
      secondary_color: 16_759_788
    }

    begin
      role.modify(**payload, reason: "Booster Roles (ID: #{event.user.id})")
    rescue Discordrb::Errors::NoPermission, Discordrb::Errors::NotFound
      event.respond(
        content: REPLY.BOOSTER_ROLE_EDIT_BOT_MAX_ROLE_BELOW, ephemeral: true
      )

      return
    end

    event.respond(
      content: REPLY.BOOSTER_ROLE_EDIT_SUCCESSFUL, ephemeral: true
    )

    ui = event.interaction.components_tree

    ui.modify_overflow_menu_item(
      "booster_gradient_set_custom",
      label: "Apply Gradient"
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_set_holographic",
      disabled: true
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_delete_gradient_1",
      disabled: true
    )

    ui.modify_overflow_menu_item(
      "booster_gradient_delete_gradient_2",
      disabled: false
    )

    event.interaction.message.edit(components: ui, has_components: true)
  end

  # Open a modal containing two color-pickers for a booster role's gradient.
  def self.booster_role_gradient_set_custom(event)
    return unless (role = booster_role_gradient_preconditions(event))

    primary_no_default = role.tertiary_color || role.color.to_i.zero?
    secondary_no_default = role.tertiary_color || !role.secondary_color

    event.show_modal(title: "Role Gradient", custom_id: "booster_role_gradient") do |modal|
      modal.label(label: "Start Color", description: "The color on the left side of the gradient.") do |label|
        label.color_picker(
          required: true,
          custom_id: "primary",
          default: primary_no_default ? nil : role.color
        )
      end

      modal.label(label: "End Color", description: "The color on the right side of the gradient.") do |label|
        label.color_picker(
          required: true,
          custom_id: "secondary",
          default: secondary_no_default ? nil : role.secondary_color
        )
      end
    end
  end
end
