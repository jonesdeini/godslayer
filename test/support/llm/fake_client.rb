# frozen_string_literal: true

module Llm
  class FakeClient
    attr_reader :model, :labeled_titles

    def initialize(*responses, model: "fake-model")
      @responses = responses
      @model = model
      @labeled_titles = []
    end

    def label_title(title)
      @labeled_titles << title
      raise "Llm::FakeClient has no response left for #{title.inspect}" if @responses.empty?

      response = @responses.shift
      raise response if response.is_a? Exception

      response
    end
  end
end
