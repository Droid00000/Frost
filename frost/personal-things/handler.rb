# frozen_string_literal: true

module AdminCommands
  extend Discordrb::EventContainer

  modal_submit(custom_id: "owner_page_evaluate") do |event|
    event.defer(ephemeral: true)
    PersonalThings.evaluate_modal_submit(event)
  end

  application_command(:next).group(:chapter) do |group|
    group.subcommand(:when) do |event|
      PersonalThings.next_chapter_when(event)
    end
  end

  button(custom_id: "owner_page_evaluate") do |event|
    PersonalThings.owner_page_evaluate(event)
  end

  button(custom_id: "owner_page_shutdown") do |event|
    event.defer_update
    PersonalThings.owner_page_shutdown(event)
  end

  button(custom_id: "owner_page_restart") do |event|
    event.defer_update
    PersonalThings.owner_page_restart(event)
  end

  button(custom_id: "owner_page_logging") do |event|
    event.defer_update
    PersonalThings.owner_page_logging(event)
  end

  application_command(:time) do |event|
    PersonalThings.time(event)
  end
end
