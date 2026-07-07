# frozen_string_literal: true

# This file is managed by scripts/update-formula.rb.
class BashPinyinCompletionRs < Formula
  desc "Bash filename completion helper with pinyin matching"
  homepage "https://github.com/AOSC-Dev/bash-pinyin-completion-rs"
  url "https://github.com/AOSC-Dev/bash-pinyin-completion-rs.git",
      tag:      "v1.0.4",
      revision: "55eec067aef1f195e5e8cec7b9de97b816c4a326"
  license "GPL-3.0-only"
  head "https://github.com/AOSC-Dev/bash-pinyin-completion-rs.git", branch: "main"

  bottle do
    root_url "https://github.com/ALLS-HX2/homebrew-bash-pinyin-completion-rs/releases/download/bash-pinyin-completion-rs-v1.0.4"
    rebuild 1
    sha256 cellar: :any_skip_relocation, arm64_sequoia: "dbb9ab68480b91b147923d86e70680feea68d0af0296c974744a1ed835031743"
    sha256 cellar: :any_skip_relocation, sequoia:       "759eeb46d445ca7c91a58f791e6853ed74742d2a4d34af4eaef2af783926f45c"
  end

  depends_on "rust" => :build
  depends_on "bash-completion@2"

  def install
    system "cargo", "install", *std_cargo_args
    (etc/"bash_completion.d").install "scripts/bash_pinyin_completion"
  end

  def caveats
    <<~EOS
      Load bash-completion in your bash startup file if you have not already:

        source "#{HOMEBREW_PREFIX}/etc/profile.d/bash_completion.sh"

      Pinyin mode can be customized with PINYIN_COMP_MODE, for example:

        export PINYIN_COMP_MODE="Quanpin,ShuangpinXiaohe"
    EOS
  end

  test do
    assert_match "Usage:", shell_output("#{bin}/bash-pinyin-completion-rs 2>&1", 1)

    candidates = testpath/"candidates"
    candidates.write "\u4e2d\u56fd\nexample\n"
    assert_equal "\u4e2d\u56fd", shell_output("#{bin}/bash-pinyin-completion-rs zg < #{candidates}").strip
  end
end
