local httpService = game:GetService('HttpService')

local SaveManager = {} do
	SaveManager.Folder = 'LinoriaLibSettings'
	SaveManager.Ignore = {}
	SaveManager.Parser = {
		Toggle = {
			Save = function(idx, object) 
				return { type = 'Toggle', idx = idx, value = object.Value } 
			end,
			Load = function(idx, data)
				if Toggles[idx] then 
					Toggles[idx]:SetValue(data.value)
				end
			end,
		},
		Slider = {
			Save = function(idx, object)
				return { type = 'Slider', idx = idx, value = tostring(object.Value) }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValue(data.value)
				end
			end,
		},
		Dropdown = {
			Save = function(idx, object)
				return { type = 'Dropdown', idx = idx, value = object.Value, mutli = object.Multi }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValue(data.value)
				end
			end,
		},
		ColorPicker = {
			Save = function(idx, object)
				return { type = 'ColorPicker', idx = idx, value = object.Value:ToHex(), transparency = object.Transparency }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValueRGB(Color3.fromHex(data.value), data.transparency)
				end
			end,
		},
		KeyPicker = {
			Save = function(idx, object)
				return { type = 'KeyPicker', idx = idx, mode = object.Mode, key = object.Value }
			end,
			Load = function(idx, data)
				if Options[idx] then 
					Options[idx]:SetValue({ data.key, data.mode })
				end
			end,
		},

		Input = {
			Save = function(idx, object)
				return { type = 'Input', idx = idx, text = object.Value }
			end,
			Load = function(idx, data)
				if Options[idx] and type(data.text) == 'string' then
					Options[idx]:SetValue(data.text)
				end
			end,
		},
	}

	function SaveManager:SetIgnoreIndexes(list)
		for _, key in next, list do
			self.Ignore[key] = true
		end
	end

	function SaveManager:SetFolder(folder)
		self.Folder = folder;
		self:BuildFolderTree()
	end

	function SaveManager:Save(name)
		if (not name) or name:gsub(' ', '') == '' then
			return false, 'no config file is selected or name is empty'
		end

		-- Validate filename
		local invalidChars = {'<', '>', ':', '"', '/', '\\', '|', '?', '*'}
		for _, char in next, invalidChars do
			if name:find(char, 1, true) then
				return false, 'invalid characters in filename'
			end
		end

		local fullPath = self.Folder .. '/settings/' .. name .. '.json'

		local data = {
			version = '1.1',
			timestamp = os.time(),
			objects = {}
		}

		local savedCount = 0
		for idx, toggle in next, Toggles do
			if self.Ignore[idx] then continue end
			if not self.Parser[toggle.Type] then continue end

			local success, result = pcall(self.Parser[toggle.Type].Save, idx, toggle)
			if success then
				table.insert(data.objects, result)
				savedCount = savedCount + 1
			end
		end

		for idx, option in next, Options do
			if not self.Parser[option.Type] then continue end
			if self.Ignore[idx] then continue end

			local success, result = pcall(self.Parser[option.Type].Save, idx, option)
			if success then
				table.insert(data.objects, result)
				savedCount = savedCount + 1
			end
		end	

		local success, encoded = pcall(httpService.JSONEncode, httpService, data)
		if not success then
			return false, 'failed to encode data: ' .. tostring(encoded)
		end

		local writeSuccess, writeError = pcall(writefile, fullPath, encoded)
		if not writeSuccess then
			return false, 'failed to write file: ' .. tostring(writeError)
		end

		return true, savedCount
	end

	function SaveManager:Load(name)
		if (not name) or name:gsub(' ', '') == '' then
			return false, 'no config file is selected or name is empty'
		end
		
		local file = self.Folder .. '/settings/' .. name .. '.json'
		if not isfile(file) then 
			return false, 'file does not exist: ' .. name
		end

		local fileContent
		local readSuccess, readError = pcall(function()
			fileContent = readfile(file)
		end)
		
		if not readSuccess then
			return false, 'failed to read file: ' .. tostring(readError)
		end

		if not fileContent or fileContent == '' then
			return false, 'file is empty'
		end

		local success, decoded = pcall(httpService.JSONDecode, httpService, fileContent)
		if not success then 
			return false, 'failed to decode JSON: ' .. tostring(decoded)
		end

		if not decoded.objects or type(decoded.objects) ~= 'table' then
			return false, 'invalid config format: missing objects array'
		end

		local loadedCount = 0
		local errorCount = 0
		local errors = {}

		for _, option in next, decoded.objects do
			if not option.type or not option.idx then
				errorCount = errorCount + 1
				table.insert(errors, 'missing type or idx')
				continue
			end

			if self.Parser[option.type] then
				task.spawn(function() 
					local loadSuccess, loadError = pcall(self.Parser[option.type].Load, option.idx, option)
					if loadSuccess then
						loadedCount = loadedCount + 1
					else
						errorCount = errorCount + 1
						table.insert(errors, tostring(loadError))
					end
				end)
			else
				errorCount = errorCount + 1
				table.insert(errors, 'unknown type: ' .. tostring(option.type))
			end
		end

		-- Wait a bit for async loads to complete
		task.wait(0.1)

		if errorCount > 0 and loadedCount == 0 then
			return false, 'failed to load any options. Errors: ' .. table.concat(errors, ', ')
		end

		return true, {loaded = loadedCount, errors = errorCount}
	end

	function SaveManager:IgnoreThemeSettings()
		self:SetIgnoreIndexes({ 
			"BackgroundColor", "MainColor", "AccentColor", "OutlineColor", "FontColor", -- themes
			"ThemeManager_ThemeList", 'ThemeManager_CustomThemeList', 'ThemeManager_CustomThemeName', -- themes
		})
	end

	function SaveManager:BuildFolderTree()
		local paths = {
			self.Folder,
			self.Folder .. '/themes',
			self.Folder .. '/settings'
		}

		for i = 1, #paths do
			local str = paths[i]
			if not isfolder(str) then
				makefolder(str)
			end
		end
	end

	function SaveManager:RefreshConfigList()
		local list = listfiles(self.Folder .. '/settings')

		local out = {}
		for i = 1, #list do
			local file = list[i]
			if file:sub(-5) == '.json' then
				-- i hate this but it has to be done ...

				local pos = file:find('.json', 1, true)
				local start = pos

				local char = file:sub(pos, pos)
				while char ~= '/' and char ~= '\\' and char ~= '' do
					pos = pos - 1
					char = file:sub(pos, pos)
				end

				if char == '/' or char == '\\' then
					table.insert(out, file:sub(pos + 1, start - 1))
				end
			end
		end
		
		return out
	end

	function SaveManager:SetLibrary(library)
		self.Library = library
	end

	function SaveManager:LoadAutoloadConfig()
		if isfile(self.Folder .. '/settings/autoload.txt') then
			local name = readfile(self.Folder .. '/settings/autoload.txt')

			local success, err = self:Load(name)
			if not success then
				return self.Library:Notify('Failed to load autoload config: ' .. err)
			end

			self.Library:Notify(string.format('Auto loaded config %q', name))
		end
	end


	function SaveManager:BuildConfigSection(tab)
		assert(self.Library, 'Must set SaveManager.Library')

		local section = tab:AddRightGroupbox('Configuration')

		section:AddInput('SaveManager_ConfigName',    { Text = 'Config name' })
		section:AddDropdown('SaveManager_ConfigList', { Text = 'Config list', Values = self:RefreshConfigList(), AllowNull = true })

		section:AddDivider()

		section:AddButton('Create config', function()
			local name = Options.SaveManager_ConfigName.Value

			if name:gsub(' ', '') == '' then 
				return self.Library:Notify('Invalid config name (empty)', 2)
			end

			local success, result = self:Save(name)
			if not success then
				return self.Library:Notify('Failed to save config: ' .. tostring(result), 3)
			end

			local count = type(result) == 'number' and result or 'unknown'
			self.Library:Notify(string.format('Created config %q (%d options saved)', name, count), 2)

			Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
			Options.SaveManager_ConfigList:SetValue(nil)
		end):AddButton('Load config', function()
			local name = Options.SaveManager_ConfigList.Value
			
			if not name or name == '' then
				return self.Library:Notify('Please select a config to load', 2)
			end

			local success, result = self:Load(name)
			if not success then
				return self.Library:Notify('Failed to load config: ' .. tostring(result), 3)
			end

			local info = type(result) == 'table' and result or {}
			local loaded = info.loaded or 'unknown'
			local errors = info.errors or 0
			
			if errors > 0 then
				self.Library:Notify(string.format('Loaded config %q (%d loaded, %d errors)', name, loaded, errors), 3)
			else
				self.Library:Notify(string.format('Loaded config %q (%d options)', name, loaded), 2)
			end
		end)

		section:AddButton('Overwrite config', function()
			local name = Options.SaveManager_ConfigList.Value
			
			if not name or name == '' then
				return self.Library:Notify('Please select a config to overwrite', 2)
			end

			local success, result = self:Save(name)
			if not success then
				return self.Library:Notify('Failed to overwrite config: ' .. tostring(result), 3)
			end

			local count = type(result) == 'number' and result or 'unknown'
			self.Library:Notify(string.format('Overwrote config %q (%d options saved)', name, count), 2)
		end)
		
		section:AddButton('Delete config', function()
			local name = Options.SaveManager_ConfigList.Value
			
			if not name or name == '' then
				return self.Library:Notify('Please select a config to delete', 2)
			end
			
			local file = self.Folder .. '/settings/' .. name .. '.json'
			if not isfile(file) then
				return self.Library:Notify('Config file does not exist', 2)
			end
			
			local success, err = pcall(delfile, file)
			if not success then
				return self.Library:Notify('Failed to delete config: ' .. tostring(err), 3)
			end
			
			self.Library:Notify(string.format('Deleted config %q', name), 2)
			Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
			Options.SaveManager_ConfigList:SetValue(nil)
		end)

		section:AddButton('Refresh list', function()
			Options.SaveManager_ConfigList:SetValues(self:RefreshConfigList())
			Options.SaveManager_ConfigList:SetValue(nil)
		end)

		section:AddButton('Set as autoload', function()
			local name = Options.SaveManager_ConfigList.Value
			writefile(self.Folder .. '/settings/autoload.txt', name)
			SaveManager.AutoloadLabel:SetText('Current autoload config: ' .. name)
			self.Library:Notify(string.format('Set %q to auto load', name))
		end)

		SaveManager.AutoloadLabel = section:AddLabel('Current autoload config: none', true)

		if isfile(self.Folder .. '/settings/autoload.txt') then
			local name = readfile(self.Folder .. '/settings/autoload.txt')
			SaveManager.AutoloadLabel:SetText('Current autoload config: ' .. name)
		end

		SaveManager:SetIgnoreIndexes({ 'SaveManager_ConfigList', 'SaveManager_ConfigName' })
	end

	SaveManager:BuildFolderTree()
end

return SaveManager
