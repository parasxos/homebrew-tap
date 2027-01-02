# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Rattle compiler, native linker and live developer tools for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/54497727b3e513f06901be9ea3fd3a996b5cf7c8/rattle-tahoe-0.4.3.tar.gz"
  version "0.4.3"
  sha256 "bfc0e894152a4904a1e5356270113255fae4798803ad9c42ea62d60cfde1639a"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "bash"
  depends_on "python@3.13"

  resource "host-a" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/54497727b3e513f06901be9ea3fd3a996b5cf7c8/rattle-host-0.4.3.tar.xz.a"
    version "0.4.3"
    sha256 "44ddfdc5f7fb0b28e5a7e4ef7f8cea284d8877329a831bf9c5f1f8e91e9154b8"
  end

  resource "host-b" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/54497727b3e513f06901be9ea3fd3a996b5cf7c8/rattle-host-0.4.3.tar.xz.b"
    version "0.4.3"
    sha256 "32884a36758271475c19f291beeed5ddc4d6010de2506baf8f14043b55e9df3d"
  end

  resource "host-c" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/54497727b3e513f06901be9ea3fd3a996b5cf7c8/rattle-host-0.4.3.tar.xz.c"
    version "0.4.3"
    sha256 "c59e38d79d15da6b5270c8eb1ea7b7a661fc6e039b82652f57f981de2f55aaab"
  end

  resource "host-d" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/54497727b3e513f06901be9ea3fd3a996b5cf7c8/rattle-host-0.4.3.tar.xz.d"
    version "0.4.3"
    sha256 "b098d8d88d56e625587294493ffae7ba8e81cdf7d73d6bb22694116c3df9d342"
  end

  resource "driver" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/54497727b3e513f06901be9ea3fd3a996b5cf7c8/rattle-driver-0.4.3.tar.gz"
    version "0.4.3"
    sha256 "4c2a43c644c4cbe679df7a8bb2252a5406224ff9f53d21dbc02066f239724c8a"
  end

  resource "proofs" do
    url "https://github.com/parasxos/rattle-arm64/releases/download/v0.4.3/rattle-proofs-0.4.3.tar.xz"
    version "0.4.3"
    sha256 "887f5c2102f8583b829a18a5f475a401bffb92029f3cd3330f089f23e202f5ef"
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
    archive.verify_checksum Checksum.new("5926ce7951c1af2a262abca7a5a88d97f3af40d6e2d1cb18a3622d16a07a785d")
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
    (bin/"rattle").write_env_script libexec/"bin/rattle", "PATH" => "#{libexec}/tools:$PATH"
    bin.install_symlink libexec/"bin/rattle-bootstrap"
    (libexec/"tools").install_symlink Formula["python@3.13"].opt_bin/"python3.13" => "python3"
    (libexec/"tools").install_symlink Formula["bash"].opt_bin/"bash"
    %w[rattle-mac rattle-live rattle-trace].each do |command|
      (bin/command).write_env_script libexec/"bin"/command, "PATH" => "#{libexec}/tools:$PATH"
    end

    records = resource("proofs")
    records.verify_download_integrity(records.cached_download)
    (libexec/"share/rattle/proofs.sha256").write "887f5c2102f8583b829a18a5f475a401bffb92029f3cd3330f089f23e202f5ef  rattle-proofs-0.4.3.tar.xz\n"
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
