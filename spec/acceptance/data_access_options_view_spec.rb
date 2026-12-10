# frozen_string_literal: true

describe "Acceptance::DataAccessOptions", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /data-access-options" do
    before do
      get "/data-access-options"
    end

    it "returns status 200" do
      expect(last_response.status).to eq 200
    end

    it "shows a back link" do
      expect(last_response.body).to have_link "Back", href: "/"
    end

    it "shows the correct header" do
      expect(last_response.body).to have_css "h1", text: "How would you like to access the data?"
    end

    it "displays the title the same as the main header value" do
      expect(last_response.body).to have_title "How would you like to access the data? – GOV.UK"
    end
  end

  describe "POST /data-access-options" do
    context "when submitting with an access type" do
      it "routes to the login page with a /property-types referer if Download files is selected" do
        post "/data-access-options", { access_type: "download" }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/type-of-properties"
      end

      it "routes to the api page if Use a developer API is selected" do
        post "/data-access-options", { access_type: "api" }

        expect(last_response.status).to eq(302)
        expect(last_response.location).to eq "http://example.org/guidance/energy-certificate-data-apis"
      end
    end

    context "when submitting without an access type" do
      it "contains the required GDS error summary" do
        post "/data-access-options"

        expect(last_response.status).to eq 200
        expect(last_response.body).to have_css "div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem"
        expect(last_response.body).to have_css "div.govuk-error-summary__body ul.govuk-list li:first a", text: "Select how you would like to access the data"
        expect(last_response.body).to have_link "Select how you would like to access the data", href: "#data_access_options-error"
        expect(last_response.body).to have_title "Error: How would you like to access the data? – GOV.UK", exact: true
      end
    end
  end
end
