# frozen_string_literal: true

describe "Acceptance::HealthCheck", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /healthcheck" do
    it "returns status 200" do
      get "/healthcheck"
      expect(last_response.status).to eq(200)
    end
  end

  describe "GET /api-healthcheck" do
    context "with a successful data-warehouse api response" do
      it "returns status 200" do
        stub_request(:get, "http://epb-data-warehouse-api/healthcheck").to_return(status: 200)
        get "/api-healthcheck"
        expect(last_response.status).to eq(200)
        expect(JSON.parse(last_response.body)).to eq("message" => "Connection to API: OK", "status" => 200)
      end
    end

    context "with an unsuccessful data-warehouse api response" do
      it "returns status 200" do
        stub_request(:get, "http://epb-data-warehouse-api/healthcheck").to_return(status: 500)
        get "/api-healthcheck"
        expect(last_response.status).to eq(500)
        expect(JSON.parse(last_response.body)).to eq("message" => "Connection to API: OK", "status" => 500)
      end
    end

    context "with a timeout" do
      it "returns status 200" do
        stub_request(:get, "http://epb-data-warehouse-api/healthcheck").to_timeout
        get "/api-healthcheck"
        expect(last_response.status).to eq(500)
        expect(JSON.parse(last_response.body)).to eq("details" => "execution expired", "error" => "Failed to reach API", "status" => 500)
      end
    end
  end
end
