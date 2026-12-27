# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Rattle compiler, native linker and live developer tools for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/413d91d2cd668ee17446b78d2d7be0aca1e7ccfa/rattle-tahoe-0.2.0.tar.gz"
  version "0.3.2"
  sha256 "42ad872f33c5a0cc84edd7461bdb995f0ea7b9ed98aa959a457ed314524ffb9e"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "bash"
  depends_on "python@3.13"

  resource "host-a" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/394e513e02d7b049615cc5d08c476687fab1ae51/rattle-host-0.3.0.tar.xz.a"
    version "0.3.0"
    sha256 "c1466801fcfbd4e61a6c564eea553beefb40a5aad429a1410088bdc9c0bbb3f4"
  end

  resource "host-b" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/394e513e02d7b049615cc5d08c476687fab1ae51/rattle-host-0.3.0.tar.xz.b"
    version "0.3.0"
    sha256 "f6878dd3d5aeecc05103762682a91cb4945b6a9c5ee255d67669876fb758a172"
  end

  resource "host-c" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/394e513e02d7b049615cc5d08c476687fab1ae51/rattle-host-0.3.0.tar.xz.c"
    version "0.3.0"
    sha256 "e656215f59322fdc24be4957a5df98f380a3a38e0f68f0c225163ad76d8f15ba"
  end

  resource "host-d" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/394e513e02d7b049615cc5d08c476687fab1ae51/rattle-host-0.3.0.tar.xz.d"
    version "0.3.0"
    sha256 "b79f761026dc0c9ba4ad832b317a1966b609ecc0e8a12f7a5783218e53f7d617"
  end

  resource "driver" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/ac98ec749e32a595f522115b27f6163ac27e7e6f/rattle-driver-0.3.2.tar.gz"
    version "0.3.2"
    sha256 "1a9073de68bdcde0284381249fd3bc441494ee7a354e00d2cf8ff46fcbb0eeb1"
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
    archive.verify_checksum Checksum.new("e863ed2e134082201cedd34afbf2f37982ce35cc2dc483ae134a1ad412c6fcfe")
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
  end

  test do
    assert_match "usage: rattle", shell_output("#{bin}/rattle --help")
    assert_predicate libexec/"share/rattle/library/std/src/lib.rt", :file?
    assert_predicate libexec/"share/rattle/host/rattle-emit", :executable?
    system bin/"rattle-mac", libexec/"examples/hello.rt", "--quick", "-o", testpath/"quick"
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
