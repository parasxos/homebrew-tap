# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Rattle compiler, native linker and live developer tools for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/413d91d2cd668ee17446b78d2d7be0aca1e7ccfa/rattle-tahoe-0.2.0.tar.gz"
  version "0.2.0"
  sha256 "42ad872f33c5a0cc84edd7461bdb995f0ea7b9ed98aa959a457ed314524ffb9e"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "bash"
  depends_on "python@3.13"

  def install
    system "/usr/bin/shasum", "-a", "256", "-c", "SHA256SUMS"
    %w[rattle-bootstrap rattle-native].each do |command|
      system "/usr/bin/codesign", "--verify", "--strict", "bin/#{command}"
    end
    libexec.install Dir["*"]
    %w[LICENSE NOTICE].each { |name| FileUtils.cp(libexec/name, prefix/name) }
    bin.install_symlink libexec/"bin/rattle-bootstrap"
    (libexec/"tools").install_symlink Formula["python@3.13"].opt_bin/"python3.13" => "python3"
    (libexec/"tools").install_symlink Formula["bash"].opt_bin/"bash"
    %w[rattle-mac rattle-live rattle-trace].each do |command|
      (bin/command).write_env_script libexec/"bin"/command, "PATH" => "#{libexec}/tools:$PATH"
    end
  end

  test do
    %w[rt crates].each do |extension|
      program = testpath/"hello-#{extension}"
      system bin/"rattle-mac", libexec/"examples/hello.#{extension}", "-o", program
      assert_equal "Hello from ARM64\n", shell_output(program)
    end
    system bin/"rattle-live", "new", "counter"
    assert_match "AWARD", (testpath/"counter/main.rt").read
    system bin/"rattle-trace", "source", "counter/main.rt", "main"
  end
end
