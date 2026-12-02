describe "Acceptance::ApiTechnicalDocumentation", type: :feature do
  include RSpecFrontendServiceMixin

  let(:base_url) { "http://get-energy-performance-data" }

  describe "get .get-energy-certificate-data.epb-frontend/api-technical-documentation" do
    include_context "when viewing api tech docs"

    let(:path) { "/api-technical-documentation" }

    context "when the start page is rendered" do
      let(:response) { get "#{base_url}#{path}" }

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "sets the cache-control header" do
        expect(response.headers["cache-control"]).to eq "no-store"
      end

      it "has the correct header" do
        expect(response.body).to have_css("h1", text: "Energy certificate data API documentation")
      end

      it "displays the tab value the same as the main header value" do
        expect(response.body).to include("Energy certificate data API documentation – GOV.UK</title>")
      end

      it "has the navigation component" do
        expect(response.body).to have_css("nav.app-subnav")
      end

      it "the navigation has a link to each page" do
        expect(response.body).to have_css("ul.app-subnav__section li", count: 9)
      end

      it "the navigation has 3 sections" do
        expect(response.body).to have_css("nav h3", text: "General documentation")
        expect(response.body).to have_css("nav h3", text: "Querying certificates")
        expect(response.body).to have_css("nav h3", text: "Downloading full data files")
      end

      it "has the correct content for rate limiting section" do
        expect(response.body).to have_css("h2", text: "Rate limiting")
        expect(response.body).to have_css("p", text: "If you continually hit this rate limit, contact us to discuss your application design and whether it’s appropriate to raise your rate limit.")
      end

      it "has the expected navigation links" do
        page_urls.each do |link|
          url = "#{path}/#{link}"
          expect(response.body).to have_css("ul.app-subnav__section li a[href='#{url}']")
        end
      end
    end

    context "when requesting each api document" do
      it "returns status 200 for each page" do
        page_urls.each do |link|
          response = get "#{base_url}#{path}/#{link}"
          expect(response.status).to eq(200)
        end
      end

      it "displays the title the same as the main header value for pages" do
        page_urls.each_with_index do |link, index|
          response = get "#{base_url}#{path}/#{link}"
          expect(response.body).to have_title "#{page_titles[index]} – GOV.UK"
        end
      end

      it "each page has the correct sections" do
        page_urls.each do |link|
          response = get "#{base_url}#{path}/#{link}"
          expect(response.body).to have_css("ul.app-subnav__section")
          expect(response.body).to have_css("h1")
          expect(response.body).to have_css("h2")
        end
      end

      it "each page has the current link class" do
        page_urls.each do |link|
          response = get "#{base_url}#{path}/#{link}"
          url = "#{path}/#{link}"
          expect(response.body).to have_css("li.app-subnav__section-item--current", count: 1)
          expect(response.body).to have_css("li.app-subnav__section-item--current a[href='#{url}']")
        end
      end

      context "when calling the pages that document endpoints" do
        it "each page has the expected sections" do
          (end_points - %w[search-certificates download/domestic download/non-domestic-recommendations download/display-recommendations]).each do |link|
            response = get "#{base_url}#{path}/#{link}"
            expect(response.body).to have_css("h2", text: "Method")
            expect(response.body).to have_css("h2", text: "Response")
            expect(response.body).to have_css("h2", text: "Example")
            expect(response.body).to include('curl <span class="s2">"http://api.get-energy-performance-data/api/')
          end
        end

        it "the combined domestic, non-domestic and display download page has a section per action and file type" do
          response = get "#{base_url}#{path}/download/domestic"
          expect(response.body).to have_css("h2", text: "Download the CSV file")
          expect(response.body).to have_css("h2", text: "Fetch information about the CSV file")
          expect(response.body).to have_css("h2", text: "Download the JSON file")
          expect(response.body).to have_css("h2", text: "Fetch information about the JSON file")
          expect(response.body).to have_css("h3", text: "Method")
          expect(response.body).to have_css("h3", text: "Response")
          expect(response.body).to have_css("h3", text: "Example")
          expect(response.body).to include('curl <span class="s2">"http://api.get-energy-performance-data/api/')

          csv_download_section = response.body[response.body.index('id="csv-download"')...response.body.index('id="csv-info"')]
          expect(csv_download_section).to include("GET /api/files/domestic/csv")
          expect(csv_download_section).to include("GET /api/files/non-domestic/csv")
          expect(csv_download_section).to include("GET /api/files/display/csv")
          expect(csv_download_section.scan("<h3 class=\"govuk-heading-s\">Response</h3>").count).to eq(1)
          expect(csv_download_section.scan("<h3 class=\"govuk-heading-s\">Example</h3>").count).to eq(1)
        end

        it "the combined non-domestic and display recommendations download page has a section per action" do
          response = get "#{base_url}#{path}/download/non-domestic-recommendations"
          expect(response.body).to have_css("h2", text: "Download the JSON file")
          expect(response.body).to have_css("h2", text: "Fetch information about the JSON file")
          expect(response.body).to have_no_css("h2", text: "Download the CSV file")
          expect(response.body).to have_css("h3", text: "Method")
          expect(response.body).to have_css("h3", text: "Response")
          expect(response.body).to have_css("h3", text: "Example")
          expect(response.body).to include('curl <span class="s2">"http://api.get-energy-performance-data/api/')

          json_download_section = response.body[response.body.index('id="json-download"')...response.body.index('id="json-info"')]
          expect(json_download_section).to include("GET /api/files/non-domestic-recommendations/json")
          expect(json_download_section).to include("GET /api/files/display-recommendations/json")
          expect(json_download_section.scan("<h3 class=\"govuk-heading-s\">Response</h3>").count).to eq(1)
          expect(json_download_section.scan("<h3 class=\"govuk-heading-s\">Example</h3>").count).to eq(1)
        end

        it "the consolidated search certificates page has a section per assessment type" do
          response = get "#{base_url}#{path}/search-certificates"
          expect(response.body).to have_css("h3", text: "Method")
          expect(response.body).to have_css("h3", text: "Response")
          expect(response.body).to have_css("h3", text: "Example")
          expect(response.body).to include('curl <span class="s2">"http://api.get-energy-performance-data/api/')
        end

        context "when calling the end point documents that have params" do
          it "each page has the expected sections" do
            end_points_params.each do |link|
              response = get "#{base_url}#{path}/#{link}"
              expect(response.body).to have_css("h2", text: "Parameters")
            end
          end
        end
      end
    end

    context "when the making a request page is rendered" do
      it "show the published url to API" do
        response = get "#{base_url}#{path}/making-a-request"
        expect(response.body).to have_css("code", text: "http://api.get-energy-performance-data")
      end

      it "show the correct curl command to API" do
        response = get "#{base_url}#{path}/making-a-request"
        expect(response.body).to include('curl <span class="s2">"http://api.get-energy-performance-data/api/')
      end
    end

    context "when requesting the codes page" do
      let(:response) { get "#{base_url}#{path}/codes" }

      it "displays the download link header" do
        expect(response.body).to have_css("h3", text: "Download in csv format")
      end

      it "displays the download link" do
        expect(response.body).to have_link("Download codes", href: "/download/codes")
      end
    end

    context "when requesting the consolidated search certificates page" do
      let(:response) { get "#{base_url}#{path}/search-certificates" }

      it "has a section for each assessment type" do
        expect(response.body).to include('id="domestic"')
        expect(response.body).to include('id="non-domestic"')
        expect(response.body).to include('id="display"')
      end

      it "only shows the council and constituency lists once" do
        expect(response.body.scan("List of council names recognised by the API").count).to eq(1)
        expect(response.body.scan("List of parliamentary constituencies recognised by the API").count).to eq(1)
      end
    end

    context "when requesting the combined domestic, non-domestic and display download page" do
      let(:response) { get "#{base_url}#{path}/download/domestic" }

      it "has a section for each action and file type" do
        expect(response.body).to include('id="csv-download"')
        expect(response.body).to include('id="csv-info"')
        expect(response.body).to include('id="json-download"')
        expect(response.body).to include('id="json-info"')
      end

      it "only shows the error codes section once" do
        expect(response.body.scan("<h2 class=\"govuk-heading-m\">Error codes</h2>").count).to eq(1)
      end
    end

    context "when old urls are requested" do
      it "redirects to the new consolidated urls" do
        redirected_urls.each do |old_link, new_location|
          response = get "#{base_url}#{path}/#{old_link}"
          expect(response.status).to eq(301)
          expect(response.headers["location"]).to end_with(new_location)
        end
      end
    end

    context "when requesting the deltas page" do
      let(:response) { get "#{base_url}#{path}/search-certificates-changed" }

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the download link header" do
        expect(response.body).to have_css("h1", text: "Search for certificates that have changed")
      end
    end

    context "when requesting the fetch certificate data page" do
      let(:response) { get "#{base_url}#{path}/fetch-certificate-data" }

      it "returns status 200" do
        expect(response.status).to eq(200)
      end

      it "displays the download link header" do
        expect(response.body).to have_css("h1", text: "Fetch certificate data")
      end
    end
  end
end
