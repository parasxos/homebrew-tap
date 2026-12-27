# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Experimental Rattle baseline compiler for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/af92ad54303c363be074d3575b57505cd54e3c00/rattle-arm64-macos15-preview.tar.gz"
  version "0.1.1"
  sha256 "df18ff3dc0d7f6955b69a3e5575687ed9b8aba30f7956644276fc2d463d22db5"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :sequoia
  depends_on "python@3.13"
  on_sequoia :or_older do
    depends_on "lld"
  end

  def install
    system "/usr/bin/shasum", "-a", "256", "-c", "SHA256SUMS"
    system "/usr/bin/codesign", "--verify", "--strict", "bin/rattle-bootstrap"
    libexec.install Dir["*"]
    %w[LICENSE NOTICE].each { |name| FileUtils.cp(libexec/name, prefix/name) }
    bin.install_symlink libexec/"bin/rattle-bootstrap"
    (libexec/"python-bin").install_symlink Formula["python@3.13"].opt_bin/"python3.13" => "python3"
    env = { "PATH" => "#{libexec}/python-bin:$PATH" }
    env["RATTLE_LLD"] = (Formula["lld"].opt_bin/"ld64.lld").to_s if MacOS.version <= :sequoia
    (bin/"rattle-mac").write_env_script libexec/"bin/rattle-mac", env
  end

  test do
    %w[rt crates].each do |extension|
      program = testpath/"hello-#{extension}"
      system bin/"rattle-mac", libexec/"examples/hello.#{extension}", "-o", program
      assert_equal "Hello from ARM64\n", shell_output(program)
    end
  end
end
