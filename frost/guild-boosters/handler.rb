# frozen_string_literal: true

module BoosterCommands
  extend Discordrb::EventContainer

  overflow_menu(custom_id: /booster_role_gradient./) do |event|
    Boosters.booster_role_gradient_menu(event)
  end

  modal_submit(custom_id: "booster_role_gradient") do |event|
    Booster.booster_role_gradient_modal(event)
  end

  application_command(:booster).group(:role) do |group|
    group.subcommand(:gradient) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_role_gradient(event)
    end

    group.subcommand(:delete) do |event|
      event.defer(ephemeral: true)
      Boosters.booster_role_delete(event)
    end

    group.subcommand(:claim) do |event|
      event.defer(ephemeral: false)
      Boosters.booster_role_claim(event)
    end

    group.subcommand(:edit) do |event|
      event.defer(ephemeral: false)
      Boosters.booster_role_edit(event)
    end
  end
end
