# frozen_string_literal: true

describe "Acceptance::FileDownload", type: :feature do
  include RSpecFrontendServiceMixin

  it_behaves_like "an api restricted path", "/download"
  it_behaves_like "an api restricted path", "/download/all"

  describe "GET /download" do
    let(:file_name) do
      "output/323eee63-6c56-4e77-9e36-7699f4cb240.csv"
    end

    context "when a file is found" do
      it "redirects to file download" do
        get "/download?file=output/323eee63.csv", {}, { "rack.session" => { email_address: "test@email.com" } }
        expect(last_response.status).to eq 302
        expect(last_response.location).to start_with "https://user-data.s3.us-stubbed-1.amazonaws.com/output/323eee63.csv?X-Amz-Algorithm=AWS4-HMAC"
      end
    end

    context "when no file is found" do
      let(:get_presigned_url_use_case) { instance_double(UseCase::GetPresignedUrl) }

      let(:app) do
        Rack::Builder.new do
          run FrontendService.new
        end
      end

      it "raises a 404" do
        allow(UseCase::GetPresignedUrl).to receive(:new).and_return(get_presigned_url_use_case)
        allow(get_presigned_url_use_case).to receive(:execute).and_raise(Errors::FileNotFound)
        get "/download?file=none.csv", {}, { "rack.session" => { email_address: "test@email.com" } }

        expect(last_response.status).to eq 404
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end
  end

  describe "GET /download/all" do
    %w[domestic non-domestic display].each do |type|
      context "when the request received with for #{type}" do
        it "redirects to the download" do
          get "/download/all?property_type=#{type}", {}, { "rack.session" => { email_address: "test@email.com" } }
          expect(last_response.status).to eq 302
          expect(last_response.location).to start_with "https://user-data.s3.us-stubbed-1.amazonaws.com/full-load/#{type}-csv.zip?X-Amz-Algorithm=AWS4-HMAC"
        end
      end
    end

    context "when no file is found" do
      let(:get_presigned_url_use_case) { instance_double(UseCase::GetPresignedUrl) }

      let(:app) do
        Rack::Builder.new do
          run FrontendService.new
        end
      end

      it "raises a 404" do
        allow(UseCase::GetPresignedUrl).to receive(:new).and_return(get_presigned_url_use_case)
        allow(get_presigned_url_use_case).to receive(:execute).and_raise(Errors::FileNotFound)
        get "/download/all?property_type=domestic", {}, { "rack.session" => { email_address: "test@email.com" } }

        expect(last_response.status).to eq 404
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end

    context "when the request received with invalid property type" do
      it "returns status 404" do
        get "/download/all?property_type=invalid", {}, { "rack.session" => { email_address: "test@email.com" } }
        expect(last_response.status).to eq 404
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end
  end

  describe "GET /download/code" do
    let(:response) do
    end

    it "redirects to the file download" do
      get "/download/codes"
      expect(last_response.status).to eq 302
      expect(last_response.location).to start_with "https://user-data.s3.us-stubbed-1.amazonaws.com/codes.csv?X-Amz-Algorithm=AWS4-HMAC"
    end

    context "when no file is found" do
      let(:get_presigned_url_use_case) { instance_double(UseCase::GetPresignedUrl) }

      let(:app) do
        Rack::Builder.new do
          run FrontendService.new
        end
      end

      it "raises a 404" do
        allow(UseCase::GetPresignedUrl).to receive(:new).and_return(get_presigned_url_use_case)
        allow(get_presigned_url_use_case).to receive(:execute).and_raise(Errors::FileNotFound)
        get "/download/codes"

        expect(last_response.status).to eq 404
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end
  end

  describe "GET /download/data-dictionary" do
    %w[domestic non-domestic display].each do |type|
      context "when the request received with for #{type}" do
        it "returns the download" do
          get "/download/data-dictionary?property_type=#{type}"

          file_name = "#{type.tr('-', '_')}_data_dictionary.csv"

          expect(last_response.status).to eq 200
          expect(last_response.headers["Cache-Control"]).to eq "no-store"
          expect(last_response.headers["Content-Type"]).to eq "text/csv;charset=utf-8"
          expect(last_response.headers["Content-Disposition"]).to eq "attachment; filename=\"#{file_name}\""
          expect(last_response.body.force_encoding("utf-8")).to eq File.read("data/#{file_name}")
        end
      end
    end

    context "when property_type is missing" do
      it "returns not found" do
        get "/download/data-dictionary"

        expect(last_response.status).to eq 404
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end

    context "when property_type is invalid" do
      it "returns not found" do
        get "/download/data-dictionary?property_type=invalid"

        expect(last_response.status).to eq 404
        expect(last_response.body).to have_css "h1", text: "Page not found"
      end
    end
  end
end
