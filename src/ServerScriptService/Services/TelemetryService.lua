-- The measuring the forge purchase core calls.
local AnalyticsService = game:GetService("AnalyticsService")

local TelemetryService = {}

function TelemetryService.custom(player, name, value, fields)
	local ok, problem = pcall(function()
		AnalyticsService:LogCustomEvent(player, name, value, {
			[Enum.AnalyticsCustomFieldKeys.CustomField01.Name] = fields and tostring(fields.key) or "",
		})
	end)
	if not ok then
		warn(`Telemetry {name} failed: {problem}`)
	end
end

return TelemetryService
