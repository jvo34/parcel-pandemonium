local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteService = {}
RemoteService._remotes = {}

function RemoteService:Init(context)
    self._context = context
    local remotesFolder = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotesFolder then
        remotesFolder = Instance.new("Folder")
        remotesFolder.Name = "Remotes"
        remotesFolder.Parent = ReplicatedStorage
    end

    for key, remoteName in pairs(context.Config.Remotes) do
        local className = "RemoteEvent"
        if string.sub(key, 1, 7) == "Request" then
            className = "RemoteFunction"
        end

        local existing = remotesFolder:FindFirstChild(remoteName)
        if existing and existing.ClassName ~= className then
            existing:Destroy()
            existing = nil
        end

        if not existing then
            existing = Instance.new(className)
            existing.Name = remoteName
            existing.Parent = remotesFolder
        end

        self._remotes[remoteName] = existing
    end
end

function RemoteService:GetRemote(remoteName)
    return self._remotes[remoteName]
end

return RemoteService
