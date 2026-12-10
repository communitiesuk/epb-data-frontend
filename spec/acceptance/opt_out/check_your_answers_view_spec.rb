# frozen_string_literal: true

describe "Controller::OptOutController", type: :feature do
  include RSpecFrontendServiceMixin

  let(:valid_session) do
    {
      email_address: "test@email.com",
      opt_out_name: "Testy McTestFace",
      opt_out_certificate_number: "1234-1234-1234-1234-1234",
      opt_out_address_line1: "123 Fake Street",
      opt_out_address_line2: "Big Estate",
      opt_out_address_town: "Some Town",
      opt_out_address_postcode: "SW1A 1AA",
      opt_out_owner: "yes",
    }
  end

  it_behaves_like "an opt-out restricted path", "/opt-out/check-your-answers"
  it_behaves_like "an opt-out restricted path", "/opt-out/check-your-answers", method: :post

  describe "GET /opt-out/check-your-answers" do
    context "when the page is rendered" do
      before do
        get "/opt-out/check-your-answers", {}, { "rack.session" => valid_session }
      end

      it "returns status 200" do
        expect(last_response.status).to eq 200
      end

      it "contains the correct page title" do
        expect(last_response.body).to have_css("h1", text: "Check your answers before submitting your request")
      end

      include_examples "opt-out layout"

      it "does not show a back link" do
        expect(last_response.body).to have_no_link("Back")
      end

      it "shows the correct content for confirmation section" do
        expect(last_response.body).to have_css("h1", text: "Confirmation")
        expect(last_response.body).to have_field "I confirm that these details are correct"
      end

      it "shows the full name" do
        expect(last_response.body).to have_css("#full-name-value", text: "Testy McTestFace")
      end

      it "shows the email address" do
        expect(last_response.body).to have_css("#email-address-value", text: "test@email.com")
      end

      it "shows the relationship to the property" do
        expect(last_response.body).to have_css("#property-relationship-value", text: "Owner")
      end

      it "shows the certificate number" do
        expect(last_response.body).to have_css("#certificate-number-value", text: "1234-1234-1234-1234-1234")
      end
    end

    context "when the page is rendered with occupant" do
      it "returns status 200" do
        get "/opt-out/check-your-answers", {}, { "rack.session" => valid_session.merge(opt_out_owner: "no", opt_out_occupant: "yes") }

        expect(last_response.status).to eq(200)
      end
    end

    %i[opt_out_name opt_out_certificate_number opt_out_address_line1 opt_out_address_postcode].each do |part|
      context "when the #{part} data is missing from the session" do
        it "redirects to the opt-out start page" do
          get "/opt-out/check-your-answers", {}, { "rack.session" => valid_session.without(part) }

          expect(last_response.status).to eq 302
          expect(last_response.location).to eq "http://example.org/opt-out"
        end
      end
    end

    context "when the owner and occuier are missing session" do
      it "redirects to the opt-out start page" do
        get "/opt-out/check-your-answers", {}, { "rack.session" => valid_session.without(:opt_out_owner, :opt_out_occupant) }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out"
      end
    end

    context "when the owner and occuier are no" do
      it "redirects to the opt-out start page" do
        get "/opt-out/check-your-answers", {}, { "rack.session" => valid_session.merge(opt_out_owner: "no", opt_out_occupant: "no") }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out"
      end
    end
  end

  describe "POST /opt-out/check-your-answers" do
    let(:use_case) { instance_double(UseCase::SendOptOutRequestEmail) }
    let(:app) do
      Rack::Builder.new do
        run FrontendService.new
      end
    end

    before do
      allow(use_case).to receive(:execute)
      allow(UseCase::SendOptOutRequestEmail).to receive(:new).and_return(use_case)
    end

    context "when submitting the form without errors" do
      before do
        post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session }
      end

      it "redirects to the received page" do
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/received"
      end

      it "sends a notification" do
        expect(use_case).to have_received(:execute).with(
          owner_or_occupier: "Owner",
          name: "Testy McTestFace",
          certificate_number: "1234-1234-1234-1234-1234",
          address_line1: "123 Fake Street",
          address_line2: "Big Estate",
          town: "Some Town",
          postcode: "SW1A 1AA",
          email: "test@email.com",
        ).once
      end

      it "has the 'submitted' session value" do
        expect(last_request.env["rack.session"]["opt_out_submitted"]).to be true
      end
    end

    context "when the confirmation checkbox is not checked" do
      it "re-renders the check your answers page with an error message" do
        post "/opt-out/check-your-answers", {}, { "rack.session" => valid_session }

        expect(last_response.status).to eq 200
        expect(last_response.body).to have_css("div.govuk-error-summary h2.govuk-error-summary__title", text: "There is a problem")
        expect(last_response.body).to have_css("div.govuk-error-summary__body ul.govuk-list li:first a", text: "You must check the box to submit the request")
        expect(last_response.body).to have_link("You must check the box to submit the request", href: "#confirmation-error")
        expect(use_case).not_to have_received(:execute)
      end
    end

    context "when the use case raises a NotifyServerError" do
      it "retries the use case 3 times" do
        allow(use_case).to receive(:execute).and_raise(Errors::NotifyServerError)
        post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session }

        expect(use_case).to have_received(:execute).exactly(3)
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/received"
      end
    end

    context "when the use case raises a NotifyServerError once" do
      it "retries the use case 2 times" do
        calls = 0
        allow(use_case).to receive(:execute) do
          calls += 1
          raise Errors::NotifyServerError if calls == 1

          true
        end

        post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session }

        expect(use_case).to have_received(:execute).exactly(2)
        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out/received"
      end
    end

    context "when the use case raises a NotifySendEmailError" do
      it "fails with 500 error code" do
        allow(use_case).to receive(:execute).and_raise(Errors::NotifySendEmailError)
        expect {
          post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session }
        }.to raise_error Errors::NotifySendEmailError
      end
    end

    context "when confirmation is missing from the params" do
      it "shows an error page" do
        post "/opt-out/check-your-answers", {}, { "rack.session" => valid_session }

        expect(last_response.status).to eq 200
        expect(last_response.body).to have_title "Opting out an EPC – GOV.UK"
      end
    end

    %i[opt_out_name opt_out_certificate_number opt_out_address_line1 opt_out_address_postcode].each do |part|
      context "when the #{part} data is missing from the session" do
        it "redirects to the opt-out start page" do
          post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session.without(part) }

          expect(last_response.status).to eq 302
          expect(last_response.location).to eq "http://example.org/opt-out"
        end
      end
    end

    context "when the owner and occuier are missing session" do
      it "redirects to the opt-out start page" do
        post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session.without(:opt_out_owner, :opt_out_occupant) }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out"
      end
    end

    context "when the owner and occuier are no" do
      it "redirects to the opt-out start page" do
        post "/opt-out/check-your-answers", { confirmation: "checked" }, { "rack.session" => valid_session.merge(opt_out_owner: "no", opt_out_occupant: "no") }

        expect(last_response.status).to eq 302
        expect(last_response.location).to eq "http://example.org/opt-out"
      end
    end
  end
end
