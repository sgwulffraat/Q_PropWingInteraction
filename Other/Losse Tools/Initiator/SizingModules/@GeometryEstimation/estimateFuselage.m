function estimateFuselage(obj)
%ESTIMATEFUSELAGE Estimates the fuselage size

% % Get position of front spar at the root
% xFrontSparRoot = obj.Controller.getSetting('MainWingXPosition');
% 
% % Overwrite with Module Inputs, if given
% if ~isempty(obj.ModuleInput) 
%     if isfield(obj.ModuleInput,'xFrontSparRoot')
%         xFrontSparRoot = obj.ModuleInput.xFrontSparRoot;
%     elseif isfield(obj.ModuleInput,'MainWingXPosition')
%         xFrontSparRoot = obj.ModuleInput.MainWingXPosition;
%     end
% end
% 
% FCinput.xFrontSparRoot = xFrontSparRoot;
% 
% obj.Controller.writeModuleInput('FuselageConfigurator',FCinput);
% 
% %% Run Fuselage Configurator module
% 
% % obj.Controller.resetModule('FuselageConfigurator');
% obj.Controller.runModule('FuselageConfigurator');
% % FCoutput = obj.Controller.getModuleResults('FuselageConfigurator');

end