return {
  "mfussenegger/nvim-dap",
  opts = function()
    local dap = require("dap")

    -- 1. Safely initalize config tables
    dap.configurations.javascript = dap.configurations.javascript or {}
    dap.configurations.typescript = dap.configurations.typescript or {}

    -- Typescript Jest Configuration Debugger
    local jest_config = {
      -- Node Debugging Adapter
      type = "pwa-node",
      -- Two possible values 'launch' or 'attach'
      -- launch is for starting the process not for waiting one to exist
      request = "launch",
      -- Name label, UI
      name = "Debug Jest",
      -- The actual binary to run, the executer
      runtimeExecutable = "node",
      -- Along with the Executable constructs this command
      -- 'node /path/to/your/project/node_modules/.bin/jest --runInBand'
      runtimeArgs = {
        "${workspaceFolder}/node_modules/.bin/jest",
        "--runInBand",
      },
      -- ${workspaceFolder} is a variable that dap resolves automatically
      rootPath = "${workspaceFolder}",
      cwd = "${workspaceFolder}",
      -- Force output to the DAP REPL / internal console
      console = "internalConsole",
      internalConsoleOptions = "neverOpen",
    }

    -- 2. Insert the config inside the tables

    table.insert(require("dap").configurations.typescript, jest_config)
    table.insert(require("dap").configurations.javascript, jest_config)
  end,
}
