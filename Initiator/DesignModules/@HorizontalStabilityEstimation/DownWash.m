function geom = DownWash(obj,incase)
% Function to define geometry affected by slipstream
% Syntax
% geom = DownWash(obj,incase)
% Input: 
% obj       =   HSE object
% incase    =   cases{i} (pick one per function call to determine effect)
% Output: 
% geom      =   object containing propeller slipstream properties
% -------------------------------------------------
Tail    = obj.Aircraft.Parts.HorizontalStabiliser;
Wing    = obj.Aircraft.Parts.MainWing;
Engines = obj.Aircraft.findPart('Engine');

% Cycle through engines
%for i = 1:length(Engines)
if abs(Engines{1}.Location) == abs(Engines{2}.Location)
    % Assumption: all engines equal
    incase.Engine = Engines{1};
    switch Engines{1}.Location
        case 'Main Wing'                            % Run SlipSection for each surface
            geom.wing = SlipSection(obj,Wing,incase);
            geom.tail = SlipSection(obj,Tail,incase);
        case {'Horizontal Stabiliser','Fuselage'}   % Wing unaffected by the power-on
            geom.wing = nan();
            geom.tail = SlipSection(obj,Tail,incase);
        otherwise 
            obj.showMessage('Method not implemented - use two equal engine designs')
            keyboard
    end
end
end
