# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /opt-out" do
    before do
      get "/opt-out"
    end

    it "returns status 200" do
      expect(last_response.status).to eq 200
    end

    it "displays the title as expected" do
      expect(last_response.body).to have_css "h1", text: "Opting out an EPC"
    end

    include_examples "opt-out layout"

    it "has a link for viewing the guidance page" do
      expect(last_response.body).to have_link "View the guidance", href: "https://www.gov.uk/guidance/energy-performance-certificates-opt-out-of-public-disclosure"
    end

    it "has a link to continue to opt_out reason page" do
      expect(last_response.body).to have_link "Continue", href: "/opt-out/reason"
    end
  end
end
