# frozen_string_literal: true

module Llm
  class FakeClient
    attr_reader :model, :classified_titles

    def initialize(*responses, model: "fake-model")
      @responses = responses
      @model = model
      @classified_titles = []
    end

    def classify_title(title)
      @classified_titles << title
      raise "Llm::FakeClient has no response left for #{title.inspect}" if @responses.empty?

      response = @responses.shift
      raise response if response.is_a? Exception

      response
    end
  end
end
