require "notifications/client"

module Gateway
  class NotifyGateway
    def initialize(notify_client)
      @client = notify_client
    end

    # ---
    # From: Energy Performance of Buildings Data
    # Subject: EPC opt-out request submitted
    # ---
    #
    # ((is_test??THIS HAS BEEN SENT FROM A TEST ENVIRONMENT AND WILL NOT BE PROCESSED))
    #
    # We have received your request to opt-out an EPC with the following information.
    #
    # Name: ((name))
    # Email address: ((email))
    # Relationship to property: ((owner_or_occupier))
    # EPC number: ((certificate_number))
    # Address: ((address))
    #
    # You will receive an email when the opt-out has been processed.

    def send_opt_out_email(template_id:, destination_email:, email:, is_test:, name:, owner_or_occupier:, certificate_number:, address_line1:, address_line2:, town:, postcode:)
      response = @client.send_email(
        email_address: destination_email,
        template_id:,
        personalisation: {
          is_test:,
          name:,
          email:,
          owner_or_occupier:,
          certificate_number:,
          address: [address_line1, address_line2, town, postcode].reject(&:empty?).join(", "),
        },
      )

      response.id
    rescue Notifications::Client::BadRequestError, Notifications::Client::AuthError, Notifications::Client::RateLimitError => e
      raise Errors::NotifySendEmailError, e.message
    rescue Notifications::Client::ServerError
      raise Errors::NotifyServerError
    end
  end
end
