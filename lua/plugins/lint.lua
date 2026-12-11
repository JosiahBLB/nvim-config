local M = {}

M.ensure_installed = {
  'vulture', -- python
  'cmakelint',
  'cpplint',
  'hadolint', -- docker
  'jsonlint',
  'shellcheck',
  'markdownlint',
  'yamllint',
  'vsg', -- vhdl
}

M.init = function()
  return {
    { -- Linting
      'mfussenegger/nvim-lint',
      event = { 'BufReadPre', 'BufNewFile' },
      config = function()
        local lint = require 'lint'
        lint.linters.shellcheck.args = { '-x' }

        -- VHDL Style Guide: report-only rules (e.g. prefix/suffix naming) that
        -- the conform formatter can't fix, so they'd otherwise never be shown.
        lint.linters.vsg = {
          name = 'vsg',
          cmd = 'vsg',
          stdin = false,
          append_fname = true, -- buffer path goes after the trailing '-f'
          ignore_exitcode = true, -- vsg exits 1 when violations are found
          stream = 'stdout',
          args = {
            '-of',
            'syntastic',
            '-c',
            function()
              -- nearest vsg_config.yaml above the buffer, so cwd doesn't matter
              return vim.fs.find('vsg_config.yaml', {
                upward = true,
                path = vim.fn.expand '%:p:h',
              })[1] or 'vsg_config.yaml'
            end,
            '-f',
          },
          -- ERROR: path/file.vhd(7)generic_600 -- Suffix depth with one of the following: _g
          parser = require('lint.parser').from_pattern('^(%u+): (.-)%((%d+)%)([%w_]+) %-%- (.+)$', { 'severity', 'file', 'lnum', 'code', 'message' }, {
            ERROR = vim.diagnostic.severity.WARN,
            WARNING = vim.diagnostic.severity.WARN,
          }, { source = 'vsg' }),
        }

        lint.linters_by_ft = {
          markdown = { 'markdownlint' },
          dockerfile = { 'hadolint' },
          json = { 'jsonlint' },
          cpp = { 'cpplint' },
          c = { 'cpplint' },
          cmake = { 'cmakelint' },
          python = { 'ruff', 'mypy', 'vulture' },
          sh = { 'shellcheck' },
          bash = { 'shellcheck' },
          zsh = { 'shellcheck' },
          yaml = { 'yamllint' },
          vhdl = { 'vsg' },
        }

        -- Create autocommand which carries out the actual linting
        -- on the specified events.
        local lint_augroup = vim.api.nvim_create_augroup('lint', { clear = true })
        vim.api.nvim_create_autocmd({ 'BufEnter', 'BufWritePost', 'InsertLeave' }, {
          group = lint_augroup,
          callback = function()
            -- Only run the linter in buffers that you can modify in order to
            -- avoid superfluous noise, notably within the handy LSP pop-ups that
            -- describe the hovered symbol using Markdown.
            if vim.opt_local.modifiable:get() then
              lint.try_lint()
            end
          end,
        })
      end,
    },
  }
end

return M
