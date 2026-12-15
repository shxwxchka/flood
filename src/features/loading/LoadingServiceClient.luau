local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local LoadingServiceUtils = require(script.Parent.LoadingServiceUtils)
local Charm = require(ReplicatedStorage.Packages.Charm)
local Networker = require(ReplicatedStorage.Packages.Networker)
local OutputServiceClient = require(ReplicatedStorage.Source.Features.Output.OutputServiceClient)
local Assets = require(ReplicatedStorage.Source.Game.Assets)

local LoadingServiceClient = {}

function LoadingServiceClient.init(self: LoadingServiceClient)
	self.networker = Networker.client.new("LoadingService", self)
	self.loadingStarted = Charm.atom(false)
	self.loadingFinished = Charm.atom(false)
	self.loadingCanceled = Charm.atom(false)
	self.loadingStatus = Charm.atom(nil :: string?)
	self.assetsLoaded = Charm.atom(0)
	self.maxAssetsLoaded = Charm.atom(0)
	self.currentAssetPath = Charm.atom(nil :: string?)

	task.delay(3, function()
		self:startLoading()
	end)
end

function LoadingServiceClient.startLoading(self: LoadingServiceClient)
	if self.loadingStarted() or self.loadingFinished() or self.loadingCanceled() then
		return
	end

	self.loadingStarted(true)

	local content = {} :: {
		{
			assetId: string,
			assetType: string,
			path: string,
		}
	}

	local function insertAsset(currentValue: any, assetType: string)
		if typeof(currentValue) == "table" then
			for _, nextValue in currentValue :: { [any]: any } do
				insertAsset(nextValue, assetType)
			end
		else
			table.insert(content, {
				assetId = currentValue :: string,
				assetType = assetType,
				path = LoadingServiceUtils:getPathInTable(Assets, currentValue),
			})
		end
	end

	insertAsset(Assets.materials, "material")
	insertAsset(Assets.sound, "sound")

	self.loadingStatus("soundLoading")
	self.assetsLoaded(0)
	self.maxAssetsLoaded(#content)

	for i, asset in content do
		self.assetsLoaded(i)
		self.currentAssetPath(asset.path)

		local instance

		if asset.assetType == "material" then
			instance = Instance.new("Decal")
			instance.ColorMapContent = Content.fromUri(asset.assetId)
		elseif asset.assetType == "sound" then
			instance = Instance.new("Sound")
			instance.SoundId = asset.assetId
		end

		ContentProvider:PreloadAsync({ instance }, function(_, status: Enum.AssetFetchStatus)
			if status == Enum.AssetFetchStatus.Success then
				OutputServiceClient:message('Downloaded asset: "' .. asset.path .. '"')
			elseif status == Enum.AssetFetchStatus.Failure then
				OutputServiceClient:message('Failed to download asset: "' .. asset.path .. '"', "warn")
			elseif status == Enum.AssetFetchStatus.TimedOut then
				OutputServiceClient:message('Asset downloading timed out: "' .. asset.path .. '"', "warn")
			end
		end)

		if self.loadingCanceled() then
			break
		end
	end

	self:finishLoading()
end

function LoadingServiceClient.finishLoading(self: LoadingServiceClient)
	if not self.loadingStarted() or self.loadingFinished() or self.loadingCanceled() then
		return
	end

	self.networker:fire("finished")

	self.loadingStatus(nil)
	self.loadingFinished(true)
end

function LoadingServiceClient.cancelLoading(self: LoadingServiceClient)
	if self.loadingFinished() or self.loadingCanceled() then
		return
	end

	self.networker:fire("canceled")

	self.loadingStatus(nil)
	self.loadingCanceled(true)
end

type LoadingServiceClient = typeof(LoadingServiceClient) & {
	networker: Networker.Client,
	loadingStarted: Charm.Atom<boolean>,
	loadingFinished: Charm.Atom<boolean>,
	loadingCanceled: Charm.Atom<boolean>,
	loadingStatus: Charm.Atom<string?>,
	assetsLoaded: Charm.Atom<number>,
	maxAssetsLoaded: Charm.Atom<number>,
	currentAssetPath: Charm.Atom<string?>,
}

return LoadingServiceClient :: LoadingServiceClient
