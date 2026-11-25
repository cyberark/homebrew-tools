# typed: false
# frozen_string_literal: true

require_relative 'github-update'

# This formulae will fetch the latest release from github. Versioning is
# still functional so homebrew will know which version is installed and
# when updates are available.
class SecretlessBroker < Formula
  @@repo = "cyberark/secretless-broker"
  @@ver, @@artifacts = GithubUpdate.getLatestRelease(@@repo)
  desc "Secures your apps by making them Secretless"
  homepage "https://secretless.io"
  version @@ver
  @@artifact = @@artifacts["secretless-broker_#{@@ver}_#{OS.kernel_name.downcase}_#{GithubUpdate.arch(Hardware::CPU.type)}.tar.gz"]
  url @@artifact["url"]
  sha256 @@artifact["hash"]

  # The release archive layout this formula depends on (owned by the
  # secretless-broker repo): archive name above, the SHA256SUMS asset, and the
  # starter templates under examples/homebrew/. Releases built before the
  # templates were added do not contain them, so they are installed only when
  # present.
  def install
    bin.install "secretless-broker"
    ["secretless.yml.example", ".conjurrc.example"].each do |template|
      path = "examples/homebrew/#{template}"
      (share/"secretless").install path if File.exist?(path)
    end
  end

  # `brew services start secretless-broker` turns this into a launchd plist.
  # macOS only: the config path must be absolute because launchd does not
  # expand "~".
  if OS.mac?
    service do
      name macos: "com.idira.secretless-broker"
      run [opt_bin/"secretless-broker", "-f", "#{Dir.home}/.secretless/secretless.yml"]
      keep_alive true
      run_at_load false
      working_dir var
      log_path var/"log/secretless-broker.log"
      error_log_path var/"log/secretless-broker.log"
    end
  end

  def caveats
    return unless OS.mac?
    return unless (share/"secretless/secretless.yml.example").exist?

    <<~EOS
      Create your configuration file (-n keeps an existing one):
        mkdir -p ~/.secretless
        cp -n #{share}/secretless/secretless.yml.example ~/.secretless/secretless.yml
        # Edit ~/.secretless/secretless.yml to declare your services

      For Conjur-backed services, also configure ~/.conjurrc (see
      #{share}/secretless/.conjurrc.example) and run:
        conjur login

      If your .conjurrc is at a non-default path (CONJURRC is set in your
      shell), propagate it into the service environment, because launchd does
      not inherit shell variables. Homebrew 6.0.15 or newer reads extra
      service variables from ~/.homebrew/services/#{name}.env (one KEY=value
      per line):
        mkdir -p ~/.homebrew/services
        echo 'CONJURRC=/your/path/.conjurrc' >> ~/.homebrew/services/#{name}.env
        brew services restart #{name}
      Older Homebrew ignores that file. Run `brew update` first, or start the
      broker from a shell where CONJURRC is set:
        #{opt_bin}/secretless-broker -f ~/.secretless/secretless.yml

      To start Secretless Broker:
        brew services start #{name}

      Logs: #{var}/log/secretless-broker.log
    EOS
  end

  test do
    system "#{bin}/secretless-broker", "-version"
  end
end
