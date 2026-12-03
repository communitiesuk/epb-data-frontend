# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  it_behaves_like "an opt-out restricted path", "/opt-out/received"

  describe "GET /opt-out/received" do
    context "when the user is authenticated" do
      let(:session) do
        {
          email_address: "test@email.com",
          opt_out_incorrect_epc: "yes",
          opt_out_advised_epc: "yes",
          opt_out_other_reason: "yes",
          opt_out_name: "Testy McTestFace",
          opt_out_owner: "no",
          opt_out_occupant: "yes",
          opt_out_certificate_number: "1234-4567-1234-4567-1234",
          opt_out_address_line1: "123 Fake Street",
          opt_out_address_line2: "",
          opt_out_address_town: "London",
          opt_out_address_postcode: "TE57 1NG",
          opt_out_submitted: true,
        }
      end

      before do
        get "/opt-out/received", {}, { "rack.session" => session }
      end

      it "returns status 200" do
        expect(last_response.status).to eq(200)
      end

      it "displays the title as expected" do
        expect(last_response.body).to have_css("div.govuk-panel--confirmation h1.govuk-panel__title", text: "Request received")
      end

      it "displays the sub heading as expected" do
        expect(last_response.body).to have_css("h2", text: "What happens next")
      end

      include_examples "opt-out layout"

      it "clears the opt-out session data" do
        expect(last_request.env["rack.session"]["email_address"]).to eq "test@email.com"
        expect(last_request.env["rack.session"]["opt_out_owner"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_occupant"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_name"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_certificate_number"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_address_line1"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_address_line2"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_address_town"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_address_postcode"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_incorrect_epc"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_advised_epc"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_other_reason"]).to be_nil
        expect(last_request.env["rack.session"]["opt_out_submitted"]).to be_nil
      end
    end

    context "when visited without first submitting the data" do
      it "redirects to the check your answers page" do
        get "/opt-out/received", {}, { "rack.session" => { email_address: "test@email.com" } }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/check-your-answers"
      end
    end
  end
end
