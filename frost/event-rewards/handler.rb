# frozen_string_literal: true

module EventRoleCommands
  extend Discordrb::EventContainer

  application_command(:event).subcommand(:roles) do |event|
    EventRoles.event_roles_locker(event)
  end

  select_menu(custom_id: "event_roles_locker") do |event|
    EventRoles.event_roles_locker_menu(event)
  end

  button(custom_id: /event_role_\d{1,}/) do |event|
    event.defer_update
    EventRoles.handle_locker_button(event)
  end
end
