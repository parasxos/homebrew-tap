# SPDX-License-Identifier: Apache-2.0
class RattleMacTest < Formula
  desc "Run Rattle crate and Maraca starter tests on Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/cd423337f13d91b480f832ea60fb08ac9fb4114d/macos/package/dev/rattle-mac",
      using: :nounzip
  version "0.4.1"
  sha256 "ab95ae376b8c58ba78e7ab12274ce7aadb678e23d71ca2f9e05961d04399c2e2"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "parasxos/tap/rattle-arm64"

  resource "starter.py" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/cd423337f13d91b480f832ea60fb08ac9fb4114d/community/maraca/starter.py"
    version "0.4.1"
    sha256 "adc25b1fb748fb48a73c178c87a3bc4ec1ef665292af6af52f5307acf5b32de1"
  end

  resource "test_runner.py" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/cd423337f13d91b480f832ea60fb08ac9fb4114d/macos/package/dev/host/test_runner.py"
    version "0.4.1"
    sha256 "4b55cfe18775fc4c2fc1f338ac9d8d0257478b975b7a54e3ba85f3dc2c2f4072"
  end

  resource "plain.rt" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/cd423337f13d91b480f832ea60fb08ac9fb4114d/rattle/bazel/harness/plain.rt"
    version "0.4.1"
    sha256 "cfd04eaf9ca4cd33e5d34b967744bd476bcfce43d920358a20d28b15c3c26391"
  end

  resource "protocol.rt" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/cd423337f13d91b480f832ea60fb08ac9fb4114d/rattle/bazel/harness/protocol.rt"
    version "0.4.1"
    sha256 "ea45650b4c73b7af26e05054eae94541f00778085694d0ca1a68d936c6a48b2e"
  end

  resource "with_io.rt" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/cd423337f13d91b480f832ea60fb08ac9fb4114d/rattle/bazel/harness/with_io.rt"
    version "0.4.1"
    sha256 "e820fb077cbc7a1007690b28212b8a1a3ab6f12205b9216a74c5f4870604f250"
  end

  def install
    base = Formula["parasxos/tap/rattle-arm64"].opt_prefix
    kit = base/"libexec"
    %w[LICENSE NOTICE].each { |name| FileUtils.cp(kit/name, prefix/name) }

    # Keep compiler links private and follow opt across dependency reinstalls.
    preview = libexec/"preview"
    (preview/"bin").install "rattle-mac"
    (preview/"bin/rattle-mac").chmod 0755
    tests = preview/"share/rattle/host/tests"
    tests.mkpath
    resources.each do |file|
      file.verify_download_integrity(file.cached_download)
      FileUtils.cp(file.cached_download, tests/file.name)
    end
    %w[bin/rattle-host bin/rattle-bootstrap bin/rattle-native lib tools share/rattle/macos].each do |path|
      FileUtils.ln_s kit/path, preview/path
    end

    # Only the test subcommand of 0.4.1 needs the preview. Keep builds on the kit's wrapper.
    (libexec/"bin").mkpath
    command = libexec/"bin/rattle-mac"
    command.write <<~SH
      #!/bin/sh
      set -eu
      if [ "${1-}" = test ] && [ ! -f "#{kit}/share/rattle/host/tests/test_runner.py" ]; then
        case "$(cat "#{kit}/SOURCE")" in
          579d2d49d28f9c0946e343bcca74045b042b314f) exec "#{preview}/bin/rattle-mac" "$@" ;;
          *) echo "rattle-mac-test requires rattle-arm64 0.4.1 or a kit with native tests" >&2
             exit 2 ;;
        esac
      fi
      exec "#{base}/bin/rattle-mac" "$@"
    SH
    command.chmod 0755
    (bin/"rattle-mac-test").write_env_script command, "test", {}
  end

  test do
    (testpath/"sample.rt").write <<~RT
      #![dialect(Rust)]
      #[test]
      fn sum() { assert_eq!(2 + 3, 5); }
    RT
    assert_match "sum", shell_output("#{libexec}/bin/rattle-mac test --list sample.rt")
    assert_match "1 passed, 0 failed", shell_output("#{bin}/rattle-mac-test sample.rt")
  end
end
