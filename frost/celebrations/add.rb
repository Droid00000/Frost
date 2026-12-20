# frozen_string_literal: true

module Celebrations
  # Add or update a user's birthdate.
  def self.birthday_add(event)
    unless (timezone = parse_timezone(event.options[:timezone]))
      event.edit_response(content: REPLY.INVALID_TIMEZONE)
      return
    end

    # The day that the user was born on.
    day = event.options[:day]

    # The month that the user was born on.
    month = event.options[:month]

    begin
      Date.parse("#{month}/#{day}/2000", "%m/%d/%Y")
    rescue Date::Error
      event.edit_response(content: REPLY.INVALID_BIRTHDATE)
      return
    end

    # Whether the guild is currently configured.
    is_setup = BOT.celebrations_cache.fetch_guild(event.guild_id)

    result = BOT.celebrations_cache.create_user(
      id: event.user.id,
      guild: is_setup ? event.guild_id : nil,
      birthdate: timezone.local_to_utc(Time.new(2000, month, day))
    )

    if result == :USER_ROW_UPDATE
      event.edit_response(content: REPLY.BIRTHDATE_UPDATE_SUCCESS)
    else
      event.edit_response(content: REPLY.BIRTHDATE_CREATE_SUCCESS)
    end
  end
end
