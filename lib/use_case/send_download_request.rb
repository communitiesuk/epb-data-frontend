module UseCase
  class SendDownloadRequest
    def initialize(sns_gateway:, topic_arn:)
      @sns_gateway = sns_gateway
      @topic_arn = topic_arn
    end

    # ---
    # From: Energy Performance of Buildings Data
    # Subject: ((subject))
    # ---
    #
    # Your data request at ((time)) on ((date)) is now ready.
    #
    # You requested data for:
    # * ((property_type_title)) ((include_recommendations))
    # * ((area_value))
    # * ((date_start)) - ((date_end))((show_ratings??
    # * Energy Efficiency Rating ))((efficiency_ratings))
    #
    # Download using the link below. The link will stop working after 7 days.
    #
    # ((link))
    #
    #
    # Get Help
    #
    # [Visit the guidance page](https://get-energy-performance-data.communities.gov.uk/guidance) for information on:
    #
    # * What the data contains
    # * Data methodology and limitations
    # * Using the developer API
    # * Licensing restrictions

    def execute(property_type:, date_start:, date_end:, area_type:, area_value:, efficiency_ratings:, include_recommendations:, email_address:)
      property_type = "non_domestic" if property_type == "non-domestic"

      download_request_message = {
        property_type: property_type,
        date_start: date_start,
        date_end: date_end,
        area: {
          "#{area_type}": area_value,
        },
        efficiency_ratings: efficiency_ratings,
        include_recommendations: include_recommendations,
        email_address: email_address,
      }
      @sns_gateway.send_message(@topic_arn, download_request_message)
    end
  end
end
