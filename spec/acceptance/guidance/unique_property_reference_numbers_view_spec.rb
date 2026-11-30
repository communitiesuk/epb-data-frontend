# frozen_string_literal: true

describe "Acceptance::UniquePropertyReferenceNumbers", type: :feature do
  include RSpecFrontendServiceMixin

  it_behaves_like "when checking the rendering of data passed to a guidance page", path: "/guidance/unique-property-reference-numbers", title: "Unique Property Reference Numbers in the EPC data"
end
