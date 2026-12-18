# frozen_string_literal: true

module PersonalThings
  # Interaction responses.
  REPLY = Frost::Utilities.table(
    INVALID_TIMEZONE: "Invalid timezone.",
    EVAL_NO_CONTENT: "Nothing to see here.",
    PROCESS_RESTARTING_NOW: "The bot has successfully restarted.",
    PROCESS_TERMINATING_NOW: "The bot has successfully logged out.",
    USER_NOT_BOT_OWNER: "This button can only be used by the owner."
  )
end
