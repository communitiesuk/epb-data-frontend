# frozen_string_literal: true

describe "Acceptance::FilterProperties", type: :feature do
  include RSpecFrontendServiceMixin

  let(:session) { { "rack.session" => { email_address: "test@email.com" } } }
  let(:get_download_size_use_case) { instance_double(UseCase::GetDownloadSize) }
  let(:send_sns_use_case) { instance_double(UseCase::SendDownloadRequest) }
  let(:get_file_size_use_case) { instance_double(UseCase::GetFileSize) }

  let(:app) do
    Rack::Builder.new do
      run FrontendService.new
    end
  end

  before do
    Timecop.freeze(Time.utc(2025, 4, 1))
    allow(UseCase::GetDownloadSize).to receive(:new).and_return(get_download_size_use_case)
    allow(UseCase::SendDownloadRequest).to receive(:new).and_return(send_sns_use_case)
    allow(UseCase::GetFileSize).to receive(:new).and_return(get_file_size_use_case)
    allow(ViewModels::FilterProperties).to receive(:get_full_load_file_size).and_return("3.5 GB")
  end

  it_behaves_like "an api restricted path", "/filter-properties"
  it_behaves_like "an api restricted path", "/filter-properties", method: :post

  shared_examples "a filter properties page" do |title:, start_month:|
    it "returns status 200" do
      expect(last_response.status).to eq(200)
    end

    it "sets the cache-control header" do
      expect(last_response.headers["cache-control"]).to eq "no-store"
    end

    it "shows a back link" do
      expect(last_response.body).to have_link "Back", href: "/type-of-properties"
    end

    it "shows the title" do
      expect(last_response.body).to have_title "#{title} – GOV.UK"
    end

    it "shows the main heading" do
      expect(last_response.body).to have_css "h1", text: title
    end

    it "contains a select for the month start" do
      # TODO: Bad label
      expect(last_response.body).to have_select "View results from",
                                                name: "from-month",
                                                selected: start_month,
                                                options: %w[January February March April May June July August September October November December]
    end

    it "contains a select for the year start" do
      # TODO: Missing a label
      expect(last_response.body).to have_select "from-year",
                                                name: "from-year",
                                                selected: "2008",
                                                options: ("2008".."2025").to_a
    end

    it "contains a select for the month end" do
      # TODO: Bad label
      expect(last_response.body).to have_select "to",
                                                name: "to-month",
                                                selected: "March",
                                                options: %w[January February March April May June July August September October November December]
    end

    it "contains a select for the year end" do
      # TODO: Missing a label
      expect(last_response.body).to have_select "to-year",
                                                name: "to-year",
                                                selected: "2025",
                                                options: ("2008".."2025").to_a
    end

    it "shows a radio list of search types" do
      expect(last_response.body).to have_radio_list "Select area type",
                                                    options: ["Local authority", "Parliamentary constituency", "Postcode"],
                                                    selected: "Local authority",
                                                    name: "area-type"
    end

    it "shows a select of local authorities" do
      # TODO: Check this has the right options
      expect(last_response.body).to have_select "Select local authority",
                                                name: "local-authority[]",
                                                selected: []
    end

    it "shows a select of parliamentary constituencies" do
      # TODO: Check this has the right options
      expect(last_response.body).to have_select "Select parliamentary constituency",
                                                name: "parliamentary-constituency[]",
                                                selected: []
    end

    it "shows a postcode input" do
      # TODO: Missing a label
      expect(last_response.body).to have_field "postcode", type: "text", name: "postcode"
    end

    it "shows a download all button" do
      expect(last_response.body).to have_link "Download all"
      expect(last_response.body).to have_css ".govuk-body", text: "The download will begin immediately once requested. The estimated download size is"
      expect(last_response.body).to have_css ".govuk-body", text: "3.5 GB"
    end

    it "shows a download selected submit button" do
      expect(last_response.body).to have_button "Download selected", type: "submit"
    end

    it "shows include recommendations checkbox" do
      expect(last_response.body).to have_field "Include certificate recommendations",
                                               type: "checkbox",
                                               checked: false,
                                               name: "recommendations",
                                               with: "recommendations"
    end
  end

  describe "get /filter-properties" do
    context "when property type domestic is provided" do
      before do
        get "/filter-properties?property_type=domestic", {}, session
      end

      include_examples "a filter properties page", title: "Domestic Energy Performance Certificates",
                                                   start_month: "September"

      it "shows the efficiency rating filter for domestic properties" do
        ("A".."F").each do |rating|
          expect(last_response.body).to have_field "#{rating} rating", type: "checkbox", name: "ratings[]", with: rating
        end
      end
    end

    context "when property type non-domestic is provided" do
      before do
        get "/filter-properties?property_type=non-domestic", {}, session
      end

      include_examples "a filter properties page", title: "Non-domestic Energy Performance Certificates",
                                                   start_month: "March"

      it "does not show the efficiency rating filter" do
        expect(last_response.body).to have_no_field "rating"
      end
    end

    context "when property type display is provided" do
      before do
        get "/filter-properties?property_type=display", {}, session
      end

      include_examples "a filter properties page", title: "Display Energy Certificates",
                                                   start_month: "January"

      it "does not show the efficiency rating filter" do
        expect(last_response.body).to have_no_field "rating"
      end
    end

    context "when invalid property type is provided" do
      it "returns status 404" do
        get "/filter-properties?property_type=invalid-type", {}, session
        expect(last_response.status).to eq(404)
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end

    context "when no property type is provided" do
      it "returns status 404" do
        get "/filter-properties", {}, session
        expect(last_response.status).to eq(404)
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end
  end

  describe "POST /filter-properties" do
    def post_request(type, params = {})
      filters = default_filters.merge(params)
      post "/filter-properties?property_type=#{type}", filters, session
    end

    def expect_download_all(type)
      expect(last_response.status).to eq 302
      expect(last_response.location).to eq "http://example.org/download/all?property_type=#{type}"
      expect(get_download_size_use_case).not_to have_received(:execute)
      expect(send_sns_use_case).not_to have_received(:execute)
    end

    def expect_filterd_download(type, params, download_args:, sns_args:)
      filters = default_filters.merge(params)
      expect(last_response.status).to eq 302
      expect(last_response.location).to eq "http://example.org/request-received-confirmation?property_type=#{type}&#{Rack::Utils.build_nested_query(filters)}"
      expect(get_download_size_use_case).to have_received(:execute).with(default_download_request.merge(download_args))
      expect(send_sns_use_case).to have_received(:execute).with(default_sns_request.merge(sns_args))
    end

    shared_examples "a filter properties submission" do |type|
      context "with default filters" do
        it "downloads all" do
          post_request type
          expect_download_all(type)
        end
      end

      context "with date filters" do
        it "filters by date" do
          params = { "from-year" => "2010", "from-month" => "December", "to-year" => "2012", "to-month" => "September" }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { date_start: "2010-12-01", date_end: "2012-09-30" },
                                  sns_args: { date_start: Date.new(2010, 12, 1), date_end: Date.new(2012, 9, 30) }
        end

        it "shows an error when the to date is older than the from date" do
          post_request type, { "from-year": "2012", "from-month": "February", "to-year": "2010", "to-month": "October" }

          expect(last_response.status).to eq 400
          # TODO: Missing error in page title
          # expect(last_response.body).to have_title "Error: Domestic Energy Performance Certificates – GOV.UK"
          expect(last_response.body).to have_css "div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem"
          expect(last_response.body).to have_css "div.govuk-error-summary__body ul.govuk-list li:first a", text: "Select a valid date range"
          # TODO: Should link to the the invalid field
          expect(last_response.body).to have_link "Select a valid date range", href: "#date-section"

          expect(last_response.body).to have_select "View results from", with_selected: "February"
          expect(last_response.body).to have_select "from-year", with_selected: "2012"
          expect(last_response.body).to have_select "to", with_selected: "October"
          expect(last_response.body).to have_select "to-year", with_selected: "2010"
        end

        # TODO: it "shows an error with an invalid month"
        # TODO: it "shows an error with an invalid year"
        # TODO: it "shows an error with a from date before the min date"
        # TODO: it "shows an error with a to date after the maximum"
      end

      context "with local authority filter" do
        it "filters by a single authority" do
          params = { "local-authority" => %w[Arun] }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { council: %w[Arun] },
                                  sns_args: { area_value: %w[Arun] }
        end

        it "filters by multiple authorities" do
          params = { "local-authority" => %w[Arun Brent] }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { council: %w[Arun Brent] },
                                  sns_args: { area_value: %w[Arun Brent] }
        end

        it "downloads all with select all" do
          post_request type, { "local-authority" => ["Select all"] }
          expect_download_all(type)
        end

        # TODO: it "shows an error for an invalid authority
      end

      context "with parliamentary filter" do
        it "filters by a single authority" do
          params = { "parliamentary-constituency" => %w[Ashford], "area-type" => "parliamentary-constituency" }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { constituency: %w[Ashford] },
                                  sns_args: { area_value: %w[Ashford], area_type: "parliamentary-constituency" }
        end

        it "filters by multiple authorities" do
          params = { "parliamentary-constituency" => %w[Ashford Carlisle], "area-type" => "parliamentary-constituency" }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { constituency: %w[Ashford Carlisle] },
                                  sns_args: { area_value: %w[Ashford Carlisle], area_type: "parliamentary-constituency" }
        end

        it "downloads all with select all" do
          post_request type, { "parliamentary-constituency" => ["Select all"], "area-type" => "parliamentary-constituency" }
          expect_download_all(type)
        end

        # TODO: it "shows an error for an invalid authority
      end

      context "with the postcode filter" do
        it "filters by multiple authorities" do
          params = { "postcode" => "N8 8HJ", "area-type" => "postcode" }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { postcode: "N8 8HJ" },
                                  sns_args: { area_value: "N8 8HJ", area_type: "postcode" }
        end

        it "displays an error with a partial postcode" do
          post_request type, { "postcode" => "N8", "area-type" => "postcode" }

          expect(last_response.status).to eq 400
          # TODO: Missing error in page title
          # expect(last_response.body).to have_title "Error: Domestic Energy Performance Certificates – GOV.UK"
          expect(last_response.body).to have_css "div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem"
          expect(last_response.body).to have_css "div.govuk-error-summary__body ul.govuk-list li:first a", text: "Enter a full UK postcode in the format LS1 4AP"
          # TODO: Should link to the postcode field
          expect(last_response.body).to have_link "Enter a full UK postcode in the format LS1 4AP", href: "#area-type-section"
          expect(last_response.body).to have_radio_list "Select area type", selected: "Postcode"
          # TODO: Text field has no label
          expect(last_response.body).to have_field "postcode", with: "N8"
        end

        it "displays an error with an invalid postcode" do
          post_request type, { "postcode" => "xxx xxx", "area-type" => "postcode" }

          expect(last_response.status).to eq 400
          # TODO: Missing error in page title
          # expect(last_response.body).to have_title "Error: Domestic Energy Performance Certificates – GOV.UK"
          expect(last_response.body).to have_css "div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem"
          expect(last_response.body).to have_css "div.govuk-error-summary__body ul.govuk-list li:first a", text: "Enter a valid UK postcode using only letters and numbers in the format LS1 4AP"
          # TODO: Should link to the postcode field
          expect(last_response.body).to have_link "Enter a valid UK postcode using only letters and numbers in the format LS1 4AP", href: "#area-type-section"
          expect(last_response.body).to have_radio_list "Select area type", selected: "Postcode"
          # TODO: Text field has no label
          expect(last_response.body).to have_field "postcode", with: "xxx xxx"
        end

        it "downloads all with an empty postcode" do
          post_request type, { "postcode" => "", "area-type" => "postcode" }
          expect_download_all(type)
        end
      end

      context "with missing area-type selector" do
        it "downloads all" do
          post_request type, { "area-type" => nil }
          expect_download_all(type)
        end
      end

      context "with invalid area-type selector" do
        it "downloads all" do
          post_request type, { "area-type" => "invalid" }
          expect_download_all(type)
        end
      end

      context "with recommendation checkbox" do
        it "filters with the recommendations" do
          params = { "local-authority" => %w[Arun], "recommendations" => "recommendations" }
          post_request type, params

          expect_filterd_download type, params,
                                  download_args: { council: %w[Arun] },
                                  sns_args: { area_value: %w[Arun], include_recommendations: "recommendations" }
        end

        # TODO: filter should stay selected if the page reloads
      end

      context "when no data is found for the selected filters" do
        it "shows correct required GDS error summary" do
          allow(get_download_size_use_case).to receive(:execute).and_return(0)

          post_request type, { "local-authority" => %w[Arun] }

          expect(last_response.status).to eq 400
          # TODO: Missing error in page title
          # expect(last_response.body).to have_title "Error: Domestic Energy Performance Certificates – GOV.UK"
          expect(last_response.body).to have_css "div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem"
          expect(last_response.body).to have_css "div.govuk-error-summary__body ul.govuk-list li:first a", text: "No certificates were found. Try different filters."
          expect(last_response.body).to have_link "No certificates were found. Try different filters.", href: "#filter-properties-header"
        end
      end

      # TODO: filtered download should not send additional params to the confirmation page
    end

    before do
      allow(get_download_size_use_case).to receive(:execute).and_return(100)
      allow(send_sns_use_case).to receive(:execute)
    end

    context "without property-type" do
      it "redirects to not found" do
        post "/filter-properties", {}, session

        expect(last_response.status).to eq 404
      end
    end

    context "with invalid property-type" do
      it "redirects to not found" do
        post "/filter-properties?property_type=foo", {}, session

        expect(last_response.status).to eq 404
      end
    end

    context "with domestic property type" do
      let(:default_filters) do
        {
          "from-month" => "September",
          "from-year" => "2008",
          "to-month" => "March",
          "to-year" => "2025",
          "postcode" => "",
          "local-authority" => ["Select all"],
          "parliamentary-constituency" => ["Select all"],
          "ratings" => %w[A B C D E F G],
          "area-type" => "local-authority",
        }
      end

      let(:default_download_request) do
        { constituency: nil,
          council: nil,
          date_start: "2008-09-01",
          date_end: "2025-03-31",
          eff_rating: %w[A B C D E F G],
          postcode: nil,
          property_type: "domestic" }
      end

      let(:default_sns_request) do
        { area_type: "local-authority",
          area_value: ["Select all"],
          date_start: Date.new(2008, 9, 1),
          date_end: Date.new(2025, 3, 31),
          efficiency_ratings: %w[A B C D E F G],
          email_address: "test@email.com",
          include_recommendations: nil,
          property_type: "domestic" }
      end

      it_behaves_like "a filter properties submission", "domestic"

      context "with rating filter" do
        it "filters with the recommendations" do
          params = { "ratings" => %w[A B] }
          post_request "domestic", params

          expect_filterd_download "domestic", params,
                                  download_args: { eff_rating: %w[A B] },
                                  sns_args: { efficiency_ratings: %w[A B] }
        end

        # TODO: it "shows an error with an invalid ratings filter"
      end
    end

    context "with non-domestic property type" do
      let(:default_filters) do
        {
          "from-month" => "March",
          "from-year" => "2008",
          "to-month" => "March",
          "to-year" => "2025",
          "postcode" => "",
          "local-authority" => ["Select all"],
          "parliamentary-constituency" => ["Select all"],
          "area-type" => "local-authority",
        }
      end

      let(:default_download_request) do
        { constituency: nil,
          council: nil,
          date_start: "2008-03-01",
          date_end: "2025-03-31",
          postcode: nil,
          eff_rating: nil,
          property_type: "non-domestic" }
      end

      let(:default_sns_request) do
        { area_type: "local-authority",
          area_value: ["Select all"],
          date_start: Date.new(2008, 3, 1),
          date_end: Date.new(2025, 3, 31),
          email_address: "test@email.com",
          efficiency_ratings: nil,
          include_recommendations: nil,
          property_type: "non-domestic" }
      end

      it_behaves_like "a filter properties submission", "non-domestic"
    end

    context "with display property type" do
      let(:default_filters) do
        {
          "from-month" => "January",
          "from-year" => "2008",
          "to-month" => "March",
          "to-year" => "2025",
          "postcode" => "",
          "local-authority" => ["Select all"],
          "parliamentary-constituency" => ["Select all"],
          "area-type" => "local-authority",
        }
      end

      let(:default_download_request) do
        { constituency: nil,
          council: nil,
          date_start: "2008-01-01",
          date_end: "2025-03-31",
          postcode: nil,
          eff_rating: nil,
          property_type: "display" }
      end

      let(:default_sns_request) do
        { area_type: "local-authority",
          area_value: ["Select all"],
          date_start: Date.new(2008, 1, 1),
          date_end: Date.new(2025, 3, 31),
          email_address: "test@email.com",
          efficiency_ratings: nil,
          include_recommendations: nil,
          property_type: "display" }
      end

      it_behaves_like "a filter properties submission", "display"
    end
  end
end
