# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Rattle compiler, native linker and live developer tools for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/0e874ef3f41faa1faed661222d1152e8e46a52d5/rattle-tahoe-0.4.0.tar.gz"
  version "0.4.0"
  sha256 "6b263964721a09e463ff7d987310e987621ed6d18c20f4c81986d3d8e09ac5d7"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "bash"
  depends_on "python@3.13"

  resource "host-a" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/0e874ef3f41faa1faed661222d1152e8e46a52d5/rattle-host-0.4.0.tar.xz.a"
    version "0.4.0"
    sha256 "56ed49f7add9bbcf8ad4611b55537717df6d5dc24cdfe92d0cdf46c5d19f768a"
  end

  resource "host-b" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/0e874ef3f41faa1faed661222d1152e8e46a52d5/rattle-host-0.4.0.tar.xz.b"
    version "0.4.0"
    sha256 "60fba43d1c9d0f61d5296af2e7fde6669bc6eeaee97c91d244e970a820317e12"
  end

  resource "host-c" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/0e874ef3f41faa1faed661222d1152e8e46a52d5/rattle-host-0.4.0.tar.xz.c"
    version "0.4.0"
    sha256 "b1cf3cb8520ee9dbde0bdae10270588854b564aaa4f74949b0ec75279e6a6c4d"
  end

  resource "host-d" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/0e874ef3f41faa1faed661222d1152e8e46a52d5/rattle-host-0.4.0.tar.xz.d"
    version "0.4.0"
    sha256 "464389384ba3a1e976ea4466d5a93a06ef254f81047d57b667d4b80cf6814ec0"
  end

  resource "driver" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/0e874ef3f41faa1faed661222d1152e8e46a52d5/rattle-driver-0.4.0.tar.gz"
    version "0.4.0"
    sha256 "a96ac99d6521ad7286c491b256816c860248cce0b07f6a826dc15e5727119d29"
  end

  resource "proofs" do
    url "https://github.com/parasxos/rattle-arm64/releases/download/v0.4.0/rattle-proofs-0.4.0.tar.xz"
    version "0.4.0"
    sha256 "92e968b5511abeba4374c82822a5584c13e9b3b3323d7200446e6df3a82799cf"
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
    archive.verify_checksum Checksum.new("7b39b40caa17ad4c36aa9d557cf8b7eb24d13cd25136fbd0abbd1d848918958a")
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
    (libexec/"share/rattle/proofs.sha256").write "92e968b5511abeba4374c82822a5584c13e9b3b3323d7200446e6df3a82799cf  rattle-proofs-0.4.0.tar.xz\n"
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
