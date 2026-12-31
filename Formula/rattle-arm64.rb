# SPDX-License-Identifier: Apache-2.0
class RattleArm64 < Formula
  desc "Rattle compiler, native linker and live developer tools for Apple Silicon"
  homepage "https://github.com/parasxos/rattle-arm64"
  url "https://raw.githubusercontent.com/parasxos/rattle-arm64/8c164f5f131ac1e30a01f71ec8bc34d6f4a13fd6/rattle-tahoe-0.4.1.tar.gz"
  version "0.4.1"
  sha256 "8cfe1223a8ec83445d794312332eb5ceb89ca6c98f15bcf34c55f7336b7c6828"
  license "Apache-2.0"

  depends_on arch: :arm64
  depends_on macos: :tahoe
  depends_on "bash"
  depends_on "python@3.13"

  resource "host-a" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/8c164f5f131ac1e30a01f71ec8bc34d6f4a13fd6/rattle-host-0.4.1.tar.xz.a"
    version "0.4.1"
    sha256 "401355e3901eae0b5ae10931f567e8f5b1b3c09ed90fa3f3e7dcfd23bd16f766"
  end

  resource "host-b" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/8c164f5f131ac1e30a01f71ec8bc34d6f4a13fd6/rattle-host-0.4.1.tar.xz.b"
    version "0.4.1"
    sha256 "3a99e321da4b8d5f3583dcf0fd7f22a8420cc5d4fcb11a460fd86a1ad99847f1"
  end

  resource "host-c" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/8c164f5f131ac1e30a01f71ec8bc34d6f4a13fd6/rattle-host-0.4.1.tar.xz.c"
    version "0.4.1"
    sha256 "e38620356da36ddc8a8adb32555946e59756bf777c5f7a24fda81eed3c556cfe"
  end

  resource "host-d" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/8c164f5f131ac1e30a01f71ec8bc34d6f4a13fd6/rattle-host-0.4.1.tar.xz.d"
    version "0.4.1"
    sha256 "0cde13d647bad18d5a5a0aff03e89cefcc61c0e97384c7511ce13d417a0da156"
  end

  resource "driver" do
    url "https://raw.githubusercontent.com/parasxos/rattle-arm64/8c164f5f131ac1e30a01f71ec8bc34d6f4a13fd6/rattle-driver-0.4.1.tar.gz"
    version "0.4.1"
    sha256 "3fc572abaf0be1357b827917abed3aa6e09408c3a4363ec95479ef63a6a20b7f"
  end

  resource "proofs" do
    url "https://github.com/parasxos/rattle-arm64/releases/download/v0.4.1/rattle-proofs-0.4.1.tar.xz"
    version "0.4.1"
    sha256 "216b3da5667f53b95c29f2d346793c56ce83dd42d1dba2d0bb0d103efe1fa78d"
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
    archive.verify_checksum Checksum.new("f802b7974a3d4e1a9ab04fbc2117fec79c8dd8830ce3c697dbc3caee2b9f4963")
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
    (libexec/"share/rattle/proofs.sha256").write "216b3da5667f53b95c29f2d346793c56ce83dd42d1dba2d0bb0d103efe1fa78d  rattle-proofs-0.4.1.tar.xz\n"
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
