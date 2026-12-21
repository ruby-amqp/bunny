# frozen_string_literal: true

module Bunny
  # Thread pool that dispatches consumer deliveries. Not supposed to be shared between channels
  # or threads.
  #
  # Every channel its own consumer pool.
  #
  # @private
  class ConsumerWorkPool

    #
    # API
    #

    attr_reader :threads
    attr_reader :size
    attr_reader :abort_on_exception

    def initialize(size = 1, abort_on_exception = false, shutdown_timeout = 60)
      @size  = size
      @abort_on_exception = abort_on_exception
      @shutdown_timeout = shutdown_timeout
      @shutdown_mutex = ::Mutex.new
      @shutdown_conditional = ::ConditionVariable.new
      @queue = ::Queue.new
      @paused = false
      @running = false
      @generation = 0
    end


    def submit(callable = nil, &block)
      @queue.push(callable || block)
    end

    def start
      @threads = []
      generation = @generation

      @size.times do
        t = Thread.new { run_loop(generation) }
        t.abort_on_exception = true if abort_on_exception
        @threads << t
      end

      @running = true
    end

    def running?
      @running
    end

    def backlog
      @queue.length
    end

    def busy?
      !@queue.empty?
    end

    def shutdown(wait_for_workers = false)
      was_running = running?
      @running = false

      @size.times do
        submit do |*args|
          throw :terminate
        end
      end

      return if !(wait_for_workers && @shutdown_timeout && was_running)

      @shutdown_mutex.synchronize do
        @shutdown_conditional.wait(@shutdown_mutex, @shutdown_timeout) if busy?
      end
    end

    def join(timeout = nil)
      (@threads || []).each { |t| t.join(timeout) }
    end

    def pause
      @running = false
      @paused = true
    end

    def resume
      @running = true
      @paused = false

      @threads.each { |t| t.run }
    end

    def kill
      @running = false
      @generation += 1

      # The calling thread can be one of ours, e.g. a consumer performing connection
      # recovery after a failed write. Killing it would abort the recovery, so it
      # leaves the pool when it returns to the run loop instead.
      (@threads || []).each { |t| t.kill unless t == Thread.current }
    end

    protected

    def run_loop(generation)
      catch(:terminate) do
        loop do
          Thread.stop if @paused
          break if generation != @generation
          callable = @queue.pop

          begin
            callable.call
          rescue ::StandardError => e
            # TODO: use connection logger
            $stderr.puts e.class.name
            $stderr.puts e.message
          end
        end
      end

      @shutdown_mutex.synchronize do
        @shutdown_conditional.signal unless busy?
      end
    end
  end
end
