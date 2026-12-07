# frozen_string_literal: true

describe "Acceptance::ServiceStartPage", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /" do
    before do
      get "/"
    end

    it "the title to be correct" do
      expect(last_response.body).to have_css "h1", text: "Get energy performance of buildings data"
    end

    it "has the correct Start now button" do
      expect(last_response.body).to have_link "Start now", href: "/data-access-options"
    end

    it "has the correct link to Scottish EPB Register, guidance page and EPB Register" do
      expect(last_response.body).to have_link "visit the Scottish Energy Performance Certificate Register", href: "https://www.scottishepcregister.org.uk/"
      expect(last_response.body).to have_link "visit the Energy Performance Certificate Register", href: "https://www.gov.uk/find-energy-certificate"
      expect(last_response.body).to have_link "Visit the guidance page", href: "/guidance"
    end

    it "has the Get Help or Give Feedback section" do
      expect(last_response.body).to have_css "h2", text: "Get help or give feedback"
    end

    it "has the correct MHCLG contact email" do
      expect(last_response.body).to have_text "mhclg.digital-services@communities.gov.uk"
    end

    it "sets the cache-control header" do
      expect(last_response.headers["cache-control"]).to eq "no-store"
    end
  end
end
