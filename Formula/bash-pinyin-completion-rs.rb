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
