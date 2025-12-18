function breakdown = MassCorrections(basicMasses, maxTakeoffMass, maxLandingMass, surfaces, varargin)

% Mass correction according to LR-693:
%   E. Torenbeek - Development and Application of a Comprehensive,
%   Design-sensitive Weight Predicition Method for Wing Structures
%   of Transport Category Aircraft

options.IncludeRibs = true;
options.Material = 'al7075t6';
options.WingBoxCorrection = 1.0;

options = I3.ProcessArguments(options,varargin{:});

g = 9.80665;
wTo = maxTakeoffMass*g;

% correction factor (for model tuning)
basicMasses = basicMasses * options.WingBoxCorrection;

breakdown = struct;
for idx = 1:length(surfaces)
    
    cSurface = surfaces(idx);
    
    if isfield(cSurface,'material')
        material = Material(cSurface.material);
    else
        material = Material(options.Material);
    end
    
    if cSurface.symmetric
        wingBoxMass = basicMasses(idx) * 2;
    else
        wingBoxMass = basicMasses(idx);
    end
    
    breakdown(idx).wingBox = wingBoxMass;
    
    % Ribs
    if options.IncludeRibs
        kr = 0.5e-3;  % page 12
        tRef = 1;
        
        rootSection = cSurface.section(1);
        tipSection = cSurface.section(end);
        
        tRoot = rootSection.tc * rootSection.chord;
        tTip = tipSection.tc * tipSection.chord;
        ribsMass = kr*material.Density*cSurface.area*(tRef+(tRoot+tTip)/2);
        
        breakdown(idx).ribs = ribsMass;
    end
    
    nonOptimumMass = 0;
    
    % Sheet taper and joints in skin-stringer panels and large cut-outs
    dNo = 1e-3; % page 14
    avgTc = (rootSection.tc + tipSection.tc)/2;
    nonOptimumMass = nonOptimumMass + material.Density * cSurface.area * ...
        (1+2*avgTc) * dNo;
    
    % fuselage connection
    hasSetting = isfield(cSurface,'fuselageConnection');
    
    % if setting is present, use that value, otherwise first and last surface
    % have a fuselage connection
    if hasSetting
        hasFuselage = cSurface.fuselageConnection;
    elseif idx == 1 || idx == length(surfaces)
        hasFuselage = true;
    else
        hasFuselage = false;
    end
     
    if hasFuselage
        nonOptimumMass = nonOptimumMass + 0.001 * maxTakeoffMass;
    end
    
    % undercarriage
    if isfield(cSurface,'nLandingGear') && cSurface.nLandingGear > 0
        nonOptimumMass = nonOptimumMass + 0.002 * maxLandingMass;
    end
    
    % engine mounting (extra ribs)
    if isfield(cSurface,'nEngines') && cSurface.nEngines > 0
        nonOptimumMass = nonOptimumMass + 0.025 * (1 + 0.2*cSurface.nEngines) * cSurface.engineMass;
    end
    
    breakdown(idx).nonOptimum = nonOptimumMass;
    
    % leading edges    
    if isfield(cSurface,'leDevices') && any(strcmpi(cSurface.leDevices, {'slat','kruger'}))
        kFle = 1.4;
    else
        kFle = 1;
    end
    
    breakdown(idx).leadingEdge = cSurface.leadingEdgeArea * ...
        (75 * kFle * (1 + sqrt(wTo/1e6)) / g);
    
    % detect flap type
    if isfield(cSurface,'teDevices')
        if contains(lower(cSurface.teDevices),'single')
            nSlots = 1;
        elseif contains(lower(cSurface.teDevices),'double')
            nSlots = 2;
        elseif contains(lower(cSurface.teDevices),'triple')
            nSlots = 3;
        elseif strcmpi(cSurface.teDevices, 'none')
            nSlots = 0;
        end
        
        if contains(lower(cSurface.teDevices),'fowler')
            hasFowler = true;
        else
            hasFowler = false;
        end
    else
        nSlots = 0;
        hasFowler = false;
    end
    
    % trailing edges
    switch nSlots
        case 2
            delta = 45;
        case 3
            delta = 105;
        otherwise
            delta = 0;
    end
        
    breakdown(idx).trailingEdge = cSurface.trailingEdgeArea * ...
        (60 * (1 + 1.6*sqrt(wTo/1e6)) / g) + delta;
    
    % leading edge devices
    if isfield(cSurface,'leDevices')
        switch lower(cSurface.leDevices)
            case 'slat'
                leDevicesMass = cSurface.leDevicesArea * ...
                    (160 * (1 + 0.7*sqrt(wTo/1e6)) / g);
            case 'kruger'
                leDevicesMass = cSurface.leDevicesArea * (220/g);
            otherwise
                leDevicesMass = 0;
        end
        breakdown(idx).leDevices = leDevicesMass;
    end
    
    % trailing edge devices
    if nSlots > 0
        switch nSlots
            case 1
                if hasFowler
                    kTef = 1.8;
                else
                    kTef = 1;
                end
            case 2
                if hasFowler
                    kTef = 2.5;
                else
                    kTef = 1.5;
                end
            case 3
                if hasFowler
                    kTef = 2.9;
                else
                    kTef = 2.4;
                end
            otherwise
                error('Invalid flap type.');
        end
        
        % add 5% for supports (page 21)
        breakdown(idx).teDevices = cSurface.teDevicesArea * ...
            (100 * kTef * (1 + sqrt(wTo/1e6)) / g) * 1.05;
    else
        breakdown(idx).teDevices = 0;
    end
    
    % ailerons
    if isfield(cSurface,'aileronArea')
        % add 20% for supports (page 21)
        breakdown(idx).ailerons = cSurface.aileronArea * ...
            (125 * (1 + 0.5*(wTo/1e6)^(0.25)) / g) * 1.2;
    end
    
    % spoilers
    if isfield(cSurface,'spoilerArea')
        breakdown(idx).spoilers = cSurface.spoilerArea * 110/g;
    end
end
end
