# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  describe "GET /opt-out/incorrect-epc" do
    context "when there is session data" do
      before do
        get "/opt-out/incorrect-epc", {}, { "rack.session" => { opt_out_incorrect_epc: true } }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "contains the correct h1 header" do
        expect(last_response.body).to have_css "h1", text: "What to do if your EPC is incorrect"
      end

      include_examples "opt-out layout"

      it "shows a back link and redirects to previous page" do
        expect(last_response.body).to have_link "Back", href: "/opt-out/reason"
      end
    end

    context "when there is no session data" do
      let(:response) { get "/opt-out/incorrect-epc" }

      it "returns status 302" do
        expect(response.status).to eq 302
      end

      it "completes POST and redirects to opt-out start page" do
        expect(response.location).to eq "http://example.org/opt-out"
      end
    end
  end
end
