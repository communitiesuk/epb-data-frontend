# frozen_string_literal: true

describe "Acceptance::TypeOfProperties", type: :feature do
  include RSpecFrontendServiceMixin

  let(:session) { { email_address: "email@example.com" } }

  it_behaves_like "an api restricted path", "/type-of-properties"
  it_behaves_like "an api restricted path", "/type-of-properties", method: :post

  describe "GET /type-of-properties" do
    before do
      get "/type-of-properties", {}, { "rack.session" => session }
    end

    it "returns status 200" do
      expect(last_response.status).to eq(200)
    end

    it "sets the cache-control header" do
      expect(last_response.headers["cache-control"]).to eq "no-store"
    end

    it "shows a back link" do
      expect(last_response.body).to have_link "Back", href: "/data-access-options"
    end

    it "has the correct form header" do
      expect(last_response.body).to have_css("h1", text: "What type of certificates do you want data on?")
    end

    it "displays the title the same as the main header value" do
      expect(last_response.body).to have_title "What type of certificates do you want data on? – GOV.UK"
    end
  end

  describe "POST /type-of-properties" do
    context "when submitting with a property type" do
      it "routes to the domestic page with the domestic property_type param" do
        post "/type-of-properties", { property_type: "domestic" }, { "rack.session" => session }

        expect(last_response).to be_redirect
        expect(last_response.location).to include("/filter-properties?property_type=domestic")
      end

      it "routes to the non-domestic page with the non-domestic property_type param" do
        post "/type-of-properties", { property_type: "non-domestic" }, { "rack.session" => session }

        expect(last_response).to be_redirect
        expect(last_response.location).to include("/filter-properties?property_type=non-domestic")
      end

      it "routes to the display page with the display property_type param" do
        post "http://get-energy-performance-data/type-of-properties", { property_type: "display" }, { "rack.session" => session }

        expect(last_response).to be_redirect
        expect(last_response.location).to include("/filter-properties?property_type=display")
      end
    end

    context "when submitting without deciding a property type" do
      it "contains the required GDS error summary" do
        post "/type-of-properties", {}, { "rack.session" => session }

        expect(last_response.status).to eq(200)
        expect(last_response.body).to have_css("div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem")
        expect(last_response.body).to have_css("div.govuk-error-summary__body ul.govuk-list li:first a", text: "Select a type of certificate")
        expect(last_response.body).to have_link("Select a type of certificate", href: "#property-type-error")
        expect(last_response.body).to have_title "Error: What type of certificates do you want data on? – GOV.UK", exact: true
      end
    end

    context "when submitting with an invalid property type" do
      it "contains the required GDS error summary" do
        post "/type-of-properties", { property_type: "foo" }, { "rack.session" => session }

        expect(last_response.status).to eq(200)
        expect(last_response.body).to have_css("div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem")
        expect(last_response.body).to have_css("div.govuk-error-summary__body ul.govuk-list li:first a", text: "Select a type of certificate")
        expect(last_response.body).to have_link("Select a type of certificate", href: "#property-type-error")
        expect(last_response.body).to have_title "Error: What type of certificates do you want data on? – GOV.UK", exact: true
      end
    end
  end
end
