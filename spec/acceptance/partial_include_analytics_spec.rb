# frozen_string_literal: true

describe "Partial include analytics", type: :feature do
  include RSpecFrontendServiceMixin

  before do
    allow(CGI).to receive(:h).and_return("123456")
  end

  context "when the cookie_consent cookie is null" do
    before do
      get "/"
    end

    it "returns 200" do
      expect(last_response.status).to be 200
    end

    it "includes the partial in the layout" do
      expect(last_response.body).to include "gtag/js?id=G-H8EVD5HY3G"
    end
  end

  context "when the cookie_consent cookie is true" do
    before do
      set_cookie "cookie_consent=true"
      get "/"
    end

    it "returns 200" do
      expect(last_response.status).to be 200
    end

    it "includes the partial in the layout" do
      expect(last_response.body).to include "gtag/js?id=G-H8EVD5HY3G"
    end

    it "include the gtag script" do
      expect(last_response.body).to include "gtag()"
    end
  end

  context "when the cookie_consent cookie is false" do
    before do
      set_cookie "cookie_consent=false"
      get "/"
    end

    it "returns 200" do
      expect(last_response.status).to be 200
    end

    it "does not include the partial in the layout" do
      expect(last_response.body).not_to include "gtag/js?id=G-H8EVD5HY3G"
    end

    it "does not include the gtag script" do
      expect(last_response.body).not_to include "gtag()"
    end
  end

  context "when the google_property is not set" do
    before do
      allow(ENV).to receive(:[]).and_call_original
      allow(ENV).to receive(:[]).with("GTM_PROPERTY_FINDING").and_return(nil)
      set_cookie "cookie_consent=true"
      get "/"
    end

    it "returns 200" do
      expect(last_response.status).to be 200
    end

    it "does not include the partial in the layout" do
      expect(last_response.body).not_to include "gtag/js?id=G-H8EVD5HY3G"
    end
  end
end
