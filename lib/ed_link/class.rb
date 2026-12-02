# frozen_string_literal: true

module EdLink
  class Class < Base
    
    class << self
      # https://ed.link/docs/api/v2.0/classes/graph-list-classes
      def all(params: {})
        path = '/classes'
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-list-enrollments
      def enrollments(id:, params: {})
        path = "/classes/#{segment(id)}/enrollments"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-get-class
      def find(id:, params: {})
        path = "/classes/#{segment(id)}"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-get-meeting
      def meeting(class_id:, meeting_id:, params: {})
        path = "/classes/#{segment(class_id)}/meetings/#{segment(meeting_id)}"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-list-meetings
      def meetings(id:, params: {})
        path = "/classes/#{segment(id)}/meetings"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-list-people
      def people(id:, params: {})
        path = "/classes/#{segment(id)}/people"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-list-sections
      def sections(id:, params: {})
        path = "/classes/#{segment(id)}/sections"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-list-students
      def students(id:, params: {})
        path = "/classes/#{segment(id)}/students"
        request(method: :get, path: path, params: params)
      end

      # https://ed.link/docs/api/v2.0/classes/graph-list-teachers
      def teachers(id:, params: {})
        path = "/classes/#{segment(id)}/teachers"
        request(method: :get, path: path, params: params)
      end
      
    end
  end
end