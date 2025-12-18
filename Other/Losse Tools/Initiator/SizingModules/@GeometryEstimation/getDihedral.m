function wingDihedral = getDihedral(obj)
% Get Dihedral angle, dependent on wing configuration

Engines = obj.Aircraft.findPart('Engine');

if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
    wingLocation = obj.Aircraft.ConfigurationParameters.WingLocation;
else
    wingLocation = 'low'; % warning is triggered in placement routine
end

% dihedral method from Langen's initiator
switch lower(wingLocation)
    case 'low'
        wingLocation = 0.1;
    case 'middle'
        wingLocation = 0.5;
    case 'high'
        wingLocation = 0.95;
end

switch Engines{1}.Type
    case {'TurboFan','BoostedTurboFan'}
        engOnWing = cell2mat(cellfun(@(x) strcmp(x.Location,'Main Wing'),Engines,'uniformOutput',0));
        if any(engOnWing)
            wingDihedral = 6 - (wingLocation - 0.1)*6/0.9;
        else
            wingDihedral = 2.5 - (wingLocation - 0.1)*6/0.9;
        end
    case {'TurboProp','DuctedFan','ElectroProp'}
        wingDihedral = 6 - wingLocation*5;
end

if isfield(obj.ModuleInput,'WingDihedral')
    wingDihedral = obj.ModuleInput.WingDihedral;
end

end