require "minitest/autorun"
require "yaml"

class WorkflowSafetyTest < Minitest::Test
  def workflow(name)
    YAML.load_file(".github/workflows/#{name}.yml")
  end

  def test_template_updates_cannot_run_on_default_branch
    update = workflow("update-template")
    assert_equal ["workflow_dispatch"], update.fetch(true).keys
    assert_equal "${{ github.ref_name != github.event.repository.default_branch }}", update.dig("jobs", "release", "if")
  end

  def test_setup_does_not_regenerate_live_workflows
    steps = workflow("setup").dig("jobs", "release", "steps")
    refute steps.any? { |step| step.dig("with", "command") == "update-template" }
  end

  def test_uptime_remains_scheduled_every_five_minutes
    assert_equal "*/5 * * * *", workflow("uptime").dig(true, "schedule", 0, "cron")
  end

  def test_track_probe_reads_the_current_track_path
    site = YAML.load_file(".upptimerc.yml").fetch("sites").find { |s| s["slug"] == "ais-vessel-tracks" }
    refute_nil site
    assert_equal "https://ais.openwaters.io/v1/vessels/257343400/track?limit=1", site.fetch("url")
    pattern = Regexp.new(site.fetch("__dangerous__body_down_if_regex_missing"))
    assert_match pattern, '"id":257343400'
    assert_match pattern, '"id" : 257343400'
    refute_match pattern, '"id":257343401'
    refute_match pattern, '"points":1'
  end
end
