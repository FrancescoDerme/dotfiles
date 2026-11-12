return {
    "CRAG666/code_runner.nvim",
    cmd = { "RunCode", "RunFile", "RunProject", "RunClose", "CRFiletype", "CRProjects" },
    config = function()
        require("code_runner").setup({
            mode = "toggleterm",
            filetype = {
                cpp = "cd $dir && g++ -std=c++23 -DLOCAL -O2 -I$HOME/cp $fileName -o /tmp/$fileNameWithoutExt && /tmp/$fileNameWithoutExt",
                c = "cd $dir && gcc $fileName -o /tmp/$fileNameWithoutExt && /tmp/$fileNameWithoutExt",
                python = "cd $dir && python3 -u $fileName",
            },
        })
    end,
}
