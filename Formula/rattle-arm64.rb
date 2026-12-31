# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Rattle compiler, native linker and live developer tools for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/e6af3f25c846ddf4e9f119f27f555d14c67e5c03/rattle-tahoe-0.4.2.tar.gz"
  version "0.4.2"
  sha256 "982e36588b857eefc3de6a2e2ed8580ecd936e828645d565c868dec9dd893616"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "bash"
  depends_on "python@3.13"

  resource "host-a" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/e6af3f25c846ddf4e9f119f27f555d14c67e5c03/rattle-host-0.4.2.tar.xz.a"
    version "0.4.2"
    sha256 "6d3bc69e55362dda4ad2f172880a94ece7fbf1af8be8b3d5bf8e8caa52d30f52"
  end

  resource "host-b" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/e6af3f25c846ddf4e9f119f27f555d14c67e5c03/rattle-host-0.4.2.tar.xz.b"
    version "0.4.2"
    sha256 "e097275ea1bf6447eec2c5a5dc19f9da9d23c027285a99f14d7d9aa14dbb93c5"
  end

  resource "host-c" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/e6af3f25c846ddf4e9f119f27f555d14c67e5c03/rattle-host-0.4.2.tar.xz.c"
    version "0.4.2"
    sha256 "3e159dc7be8c43fb1d637b3b98595292bf9086a0122584ebdb91bf32bbef7b39"
  end

  resource "host-d" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/e6af3f25c846ddf4e9f119f27f555d14c67e5c03/rattle-host-0.4.2.tar.xz.d"
    version "0.4.2"
    sha256 "5b3fbc6a2dfece8bb99d6bd6ed011707568fae8e28295ed8df4dd1c3d29d2401"
  end

  resource "driver" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/e6af3f25c846ddf4e9f119f27f555d14c67e5c03/rattle-driver-0.4.2.tar.gz"
    version "0.4.2"
    sha256 "e8c566c05e4c79d7f18f7224ccfaeab45a4de533f7110dbdc85914dd0cbd7ea3"
  end

  resource "proofs" do
    url "https://github.com/parasxos/rattle-arm64/releases/download/v0.4.2/rattle-proofs-0.4.2.tar.xz"
    version "0.4.2"
    sha256 "e63e44305496628062ea7dc4ac210f15f03b4234efab72b1a28c2f1d8cc715e7"
  end

  def install
    system "/usr/bin/shasum", "-a", "256", "-c", "SHA256SUMS"
    %w[rattle-bootstrap rattle-native].each do |command|
      system "/usr/bin/codesign", "--verify", "--strict", "bin/#{command}"
    end
    libexec.install Dir["*"]
    %w[LICENSE NOTICE].each { |name| FileUtils.cp(libexec/name, prefix/name) }
    # Each part has its own Homebrew digest. Check the combined archive
    # before extracting it and then verify the installed file inventory.
    archive = buildpath/"compiler.tar.xz"
    File.open(archive, "wb") do |stream|
      %w[host-a host-b host-c host-d].each do |name|
        part = resource(name)
        part.verify_download_integrity(part.cached_download)
        IO.copy_stream(part.cached_download.to_s, stream)
      end
    end
    archive.verify_checksum Checksum.new("f9eafa0d7b785b3cc7792db9c104f5ac84c8079d927071ca43c34513e5dbd635")
    system "/usr/bin/tar", "-xJf", archive
    cd "rattle" do
      system "/usr/bin/shasum", "-a", "256", "-c", "SHA256SUMS"
      %w[rattle-host antt-core].each do |command|
        system "/usr/bin/codesign", "--verify", "--strict", "bin/#{command}"
        (libexec/"bin").install "bin/#{command}"
      end
      (libexec/"share/rattle").install "share/rattle/library", "share/rattle/logic"
      (libexec/"notices/antt").install "notices/antt/hosted"
      libexec.install "SHA256SUMS" => "HOST.sha256"
    end
    resource("driver").stage do
      system "/usr/bin/shasum", "-a", "256", "-c", "SHA256SUMS"
      system "/usr/bin/codesign", "--verify", "--strict", "rattle-emit"
      (libexec/"share/rattle/host").install Dir["*"]
    end
    bin.install_symlink libexec/"bin/rattle-host" => "rattle"
    bin.install_symlink libexec/"bin/rattle-bootstrap"
    (libexec/"tools").install_symlink Formula["python@3.13"].opt_bin/"python3.13" => "python3"
    (libexec/"tools").install_symlink Formula["bash"].opt_bin/"bash"
    %w[rattle-mac rattle-live rattle-trace].each do |command|
      (bin/command).write_env_script libexec/"bin"/command, "PATH" => "#{libexec}/tools:$PATH"
    end

    records = resource("proofs")
    records.verify_download_integrity(records.cached_download)
    (libexec/"share/rattle/proofs.sha256").write "e63e44305496628062ea7dc4ac210f15f03b4234efab72b1a28c2f1d8cc715e7  rattle-proofs-0.4.2.tar.xz\n"
    system libexec/"tools/python3", "-IB", libexec/"share/rattle/host/install_proofs.py", records.cached_download
  end

  test do
    assert_match "usage: rattle", shell_output("#{bin}/rattle --help")
    assert_predicate libexec/"share/rattle/library/std/src/lib.rt", :file?
    assert_predicate libexec/"share/rattle/host/rattle-emit", :executable?
    system bin/"rattle-mac", libexec/"examples/hello.rt", "--quick", "--unproved", "-o", testpath/"quick"
    assert_equal "Hello from ARM64\n", shell_output(testpath/"quick")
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
