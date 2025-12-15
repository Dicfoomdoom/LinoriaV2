local httpService = game:GetService('HttpService')
local ThemeManager = {} do
	ThemeManager.Folder = 'LinoriaLibSettings'
	-- if not isfolder(ThemeManager.Folder) then makefolder(ThemeManager.Folder) end

	ThemeManager.Library = nil
	ThemeManager.BuiltInThemes = {
		['Default'] 		= { 1, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"1c1c1c","AccentColor":"0055ff","BackgroundColor":"141414","OutlineColor":"323232"}') },
		['BBot'] 			= { 2, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"1e1e1e","AccentColor":"7e48a3","BackgroundColor":"232323","OutlineColor":"141414"}') },
		['Fatality']		= { 3, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"1e1842","AccentColor":"c50754","BackgroundColor":"191335","OutlineColor":"3c355d"}') },
		['Jester'] 			= { 4, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"242424","AccentColor":"db4467","BackgroundColor":"1c1c1c","OutlineColor":"373737"}') },
		['Mint'] 			= { 5, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"242424","AccentColor":"3db488","BackgroundColor":"1c1c1c","OutlineColor":"373737"}') },
		['Tokyo Night'] 	= { 6, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"191925","AccentColor":"6759b3","BackgroundColor":"16161f","OutlineColor":"323232"}') },
		['Ubuntu'] 			= { 7, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"3e3e3e","AccentColor":"e2581e","BackgroundColor":"323232","OutlineColor":"191919"}') },
		['Quartz'] 			= { 8, httpService:JSONDecode('{"FontColor":"ffffff","MainColor":"232330","AccentColor":"426e87","BackgroundColor":"1d1b26","OutlineColor":"27232f"}') },
		['Dracula'] 		= { 9, httpService:JSONDecode('{"FontColor":"f8f8f2","MainColor":"282a36","AccentColor":"bd93f9","BackgroundColor":"21222c","OutlineColor":"44475a"}') },
		['Nord'] 			= { 10, httpService:JSONDecode('{"FontColor":"d8dee9","MainColor":"3b4252","AccentColor":"88c0d0","BackgroundColor":"2e3440","OutlineColor":"4c566a"}') },
		['One Dark'] 		= { 11, httpService:JSONDecode('{"FontColor":"abb2bf","MainColor":"282c34","AccentColor":"61afef","BackgroundColor":"21252b","OutlineColor":"3e4451"}') },
		['Monokai'] 		= { 12, httpService:JSONDecode('{"FontColor":"f8f8f2","MainColor":"272822","AccentColor":"a6e22e","BackgroundColor":"1e1f1c","OutlineColor":"49483e"}') },
		['Solarized'] 		= { 13, httpService:JSONDecode('{"FontColor":"839496","MainColor":"073642","AccentColor":"268bd2","BackgroundColor":"002b36","OutlineColor":"586e75"}') },
		['Catppuccin'] 		= { 14, httpService:JSONDecode('{"FontColor":"cdd6f4","MainColor":"1e1e2e","AccentColor":"89b4fa","BackgroundColor":"11111b","OutlineColor":"45475a"}') },
		['Gruvbox'] 		= { 15, httpService:JSONDecode('{"FontColor":"ebdbb2","MainColor":"3c3836","AccentColor":"fe8019","BackgroundColor":"282828","OutlineColor":"504945"}') },
		['Rose Pine'] 		= { 16, httpService:JSONDecode('{"FontColor":"e0def4","MainColor":"26233a","AccentColor":"eb6f92","BackgroundColor":"191724","OutlineColor":"403d52"}') },
		['Cyberpunk'] 		= { 17, httpService:JSONDecode('{"FontColor":"00ff41","MainColor":"0d1117","AccentColor":"00ff41","BackgroundColor":"010409","OutlineColor":"21262d"}') },
		['Ocean'] 			= { 18, httpService:JSONDecode('{"FontColor":"c7d2fe","MainColor":"1e293b","AccentColor":"38bdf8","BackgroundColor":"0f172a","OutlineColor":"334155"}') },
		['Purple Dream'] 	= { 19, httpService:JSONDecode('{"FontColor":"e9d5ff","MainColor":"2d1b3d","AccentColor":"a855f7","BackgroundColor":"1a0f2e","OutlineColor":"4c1d95"}') },
	}

	function ThemeManager:ApplyTheme(theme, animated)
		animated = animated ~= false -- default to true
		local customThemeData = self:GetCustomTheme(theme)
		local data = customThemeData or self.BuiltInThemes[theme]

		if not data then 
			return self.Library:Notify('Theme not found: ' .. tostring(theme), 3)
		end

		-- custom themes are just regular dictionaries instead of an array with { index, dictionary }
		local scheme = data[2]
		
		if animated and self.Library.EnableAnimations then
			-- Animate color transitions
			for idx, col in next, customThemeData or scheme do
				local targetColor = Color3.fromHex(col)
				local currentColor = self.Library[idx]
				
				if currentColor then
					-- Create smooth color transition
					local startTime = tick()
					local duration = 0.3
					
					task.spawn(function()
						while tick() - startTime < duration do
							local alpha = (tick() - startTime) / duration
							alpha = math.min(alpha, 1)
							
							-- Smooth interpolation
							local r = currentColor.R + (targetColor.R - currentColor.R) * alpha
							local g = currentColor.G + (targetColor.G - currentColor.G) * alpha
							local b = currentColor.B + (targetColor.B - currentColor.B) * alpha
							
							self.Library[idx] = Color3.new(r, g, b)
							
							if Options[idx] then
								Options[idx]:SetValueRGB(Color3.new(r, g, b))
							end
							
							task.wait()
						end
						
						-- Ensure final value
						self.Library[idx] = targetColor
						if Options[idx] then
							Options[idx]:SetValueRGB(targetColor)
						end
					end)
				else
					self.Library[idx] = targetColor
					if Options[idx] then
						Options[idx]:SetValueRGB(targetColor)
					end
				end
			end
		else
			-- Instant apply
			for idx, col in next, customThemeData or scheme do
				self.Library[idx] = Color3.fromHex(col)
				
				if Options[idx] then
					Options[idx]:SetValueRGB(Color3.fromHex(col))
				end
			end
		end

		self:ThemeUpdate()
	end

	function ThemeManager:ThemeUpdate()
		-- This allows us to force apply themes without loading the themes tab :)
		local options = { "FontColor", "MainColor", "AccentColor", "BackgroundColor", "OutlineColor" }
		for i, field in next, options do
			if Options and Options[field] then
				self.Library[field] = Options[field].Value
			end
		end

		self.Library.AccentColorDark = self.Library:GetDarkerColor(self.Library.AccentColor);
		self.Library:UpdateColorsUsingRegistry()
	end

	function ThemeManager:LoadDefault()		
		local theme = 'Default'
		local content = isfile(self.Folder .. '/themes/default.txt') and readfile(self.Folder .. '/themes/default.txt')

		local isDefault = true
		if content then
			if self.BuiltInThemes[content] then
				theme = content
			elseif self:GetCustomTheme(content) then
				theme = content
				isDefault = false;
			end
		elseif self.BuiltInThemes[self.DefaultTheme] then
		 	theme = self.DefaultTheme
		end

		if isDefault then
			Options.ThemeManager_ThemeList:SetValue(theme)
		else
			self:ApplyTheme(theme)
		end
	end

	function ThemeManager:SaveDefault(theme)
		writefile(self.Folder .. '/themes/default.txt', theme)
	end

	function ThemeManager:CreateThemeManager(groupbox)
		groupbox:AddLabel('Background color'):AddColorPicker('BackgroundColor', { Default = self.Library.BackgroundColor });
		groupbox:AddLabel('Main color')	:AddColorPicker('MainColor', { Default = self.Library.MainColor });
		groupbox:AddLabel('Accent color'):AddColorPicker('AccentColor', { Default = self.Library.AccentColor });
		groupbox:AddLabel('Outline color'):AddColorPicker('OutlineColor', { Default = self.Library.OutlineColor });
		groupbox:AddLabel('Font color')	:AddColorPicker('FontColor', { Default = self.Library.FontColor });

		local ThemesArray = {}
		for Name, Theme in next, self.BuiltInThemes do
			table.insert(ThemesArray, Name)
		end

		table.sort(ThemesArray, function(a, b) return self.BuiltInThemes[a][1] < self.BuiltInThemes[b][1] end)

		groupbox:AddDivider()
		groupbox:AddDropdown('ThemeManager_ThemeList', { Text = 'Theme list', Values = ThemesArray, Default = 1 })

		groupbox:AddButton('Set as default', function()
			self:SaveDefault(Options.ThemeManager_ThemeList.Value)
			self.Library:Notify(string.format('Set default theme to %q', Options.ThemeManager_ThemeList.Value))
		end)

		Options.ThemeManager_ThemeList:OnChanged(function()
			self:ApplyTheme(Options.ThemeManager_ThemeList.Value, true)
		end)

		groupbox:AddDivider()
		groupbox:AddInput('ThemeManager_CustomThemeName', { Text = 'Custom theme name' })
		groupbox:AddDropdown('ThemeManager_CustomThemeList', { Text = 'Custom themes', Values = self:ReloadCustomThemes(), AllowNull = true, Default = 1 })
		groupbox:AddDivider()
		
		groupbox:AddButton('Save theme', function() 
			self:SaveCustomTheme(Options.ThemeManager_CustomThemeName.Value)

			Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			Options.ThemeManager_CustomThemeList:SetValue(nil)
		end):AddButton('Load theme', function() 
			if Options.ThemeManager_CustomThemeList.Value then
				self:ApplyTheme(Options.ThemeManager_CustomThemeList.Value, true)
			else
				self.Library:Notify('Please select a custom theme first', 2)
			end
		end)

		groupbox:AddButton('Refresh list', function()
			Options.ThemeManager_CustomThemeList:SetValues(self:ReloadCustomThemes())
			Options.ThemeManager_CustomThemeList:SetValue(nil)
		end)

		groupbox:AddButton('Set as default', function()
			if Options.ThemeManager_CustomThemeList.Value ~= nil and Options.ThemeManager_CustomThemeList.Value ~= '' then
				self:SaveDefault(Options.ThemeManager_CustomThemeList.Value)
				self.Library:Notify(string.format('Set default theme to %q', Options.ThemeManager_CustomThemeList.Value))
			end
		end)

		ThemeManager:LoadDefault()

		local function UpdateTheme()
			self:ThemeUpdate()
		end

		-- Add debounce to prevent too many updates
		local lastUpdate = 0
		local function DebouncedUpdate()
			local now = tick()
			if now - lastUpdate < 0.1 then
				return
			end
			lastUpdate = now
			UpdateTheme()
		end

		Options.BackgroundColor:OnChanged(DebouncedUpdate)
		Options.MainColor:OnChanged(DebouncedUpdate)
		Options.AccentColor:OnChanged(DebouncedUpdate)
		Options.OutlineColor:OnChanged(DebouncedUpdate)
		Options.FontColor:OnChanged(DebouncedUpdate)
		
		-- Add random theme button for fun
		groupbox:AddDivider()
		groupbox:AddButton('Random theme', function()
			local themes = {}
			for name, _ in next, self.BuiltInThemes do
				table.insert(themes, name)
			end
			local randomTheme = themes[math.random(1, #themes)]
			Options.ThemeManager_ThemeList:SetValue(randomTheme)
			self.Library:Notify('Applied random theme: ' .. randomTheme, 2)
		end)
	end

	function ThemeManager:GetCustomTheme(file)
		local path = self.Folder .. '/themes/' .. file
		if not isfile(path) then
			return nil
		end

		local data = readfile(path)
		local success, decoded = pcall(httpService.JSONDecode, httpService, data)
		
		if not success then
			return nil
		end

		return decoded
	end

	function ThemeManager:SaveCustomTheme(file)
		if file:gsub(' ', '') == '' then
			return self.Library:Notify('Invalid file name for theme (empty)', 3)
		end

		local theme = {}
		local fields = { "FontColor", "MainColor", "AccentColor", "BackgroundColor", "OutlineColor" }

		for _, field in next, fields do
			theme[field] = Options[field].Value:ToHex()
		end

		writefile(self.Folder .. '/themes/' .. file .. '.json', httpService:JSONEncode(theme))
	end

	function ThemeManager:ReloadCustomThemes()
		local list = listfiles(self.Folder .. '/themes')

		local out = {}
		for i = 1, #list do
			local file = list[i]
			if file:sub(-5) == '.json' then
				-- i hate this but it has to be done ...

				local pos = file:find('.json', 1, true)
				local char = file:sub(pos, pos)

				while char ~= '/' and char ~= '\\' and char ~= '' do
					pos = pos - 1
					char = file:sub(pos, pos)
				end

				if char == '/' or char == '\\' then
					table.insert(out, file:sub(pos + 1))
				end
			end
		end

		return out
	end

	function ThemeManager:SetLibrary(lib)
		self.Library = lib
	end

	function ThemeManager:BuildFolderTree()
		local paths = {}

		-- build the entire tree if a path is like some-hub/phantom-forces
		-- makefolder builds the entire tree on Synapse X but not other exploits

		local parts = self.Folder:split('/')
		for idx = 1, #parts do
			paths[#paths + 1] = table.concat(parts, '/', 1, idx)
		end

		table.insert(paths, self.Folder .. '/themes')
		table.insert(paths, self.Folder .. '/settings')

		for i = 1, #paths do
			local str = paths[i]
			if not isfolder(str) then
				makefolder(str)
			end
		end
	end

	function ThemeManager:SetFolder(folder)
		self.Folder = folder
		self:BuildFolderTree()
	end

	function ThemeManager:CreateGroupBox(tab)
		assert(self.Library, 'Must set ThemeManager.Library first!')
		return tab:AddLeftGroupbox('Themes')
	end

	function ThemeManager:ApplyToTab(tab)
		assert(self.Library, 'Must set ThemeManager.Library first!')
		local groupbox = self:CreateGroupBox(tab)
		self:CreateThemeManager(groupbox)
	end

	function ThemeManager:ApplyToGroupbox(groupbox)
		assert(self.Library, 'Must set ThemeManager.Library first!')
		self:CreateThemeManager(groupbox)
	end

	ThemeManager:BuildFolderTree()
end

return ThemeManager