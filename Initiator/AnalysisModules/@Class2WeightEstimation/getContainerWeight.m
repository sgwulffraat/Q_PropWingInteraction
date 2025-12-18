function Results = getContainerWeight(obj)

fuselage = obj.Aircraft.findPart('Fuselage');

% cargo bays with container locations
CargoBays = fuselage.CargoBays;

uldpos = [];
masspos = [];
for j = 1:length(CargoBays)
    curbay = CargoBays{j};
    if strcmpi(curbay.CargoType.Type,'ULD')
        uldpos = [uldpos; curbay.CGs];
        masspos = [masspos; curbay.CargoType.ULDData.MassEmpty .* ones(length(curbay.CGs(:,1)),1)];
    end
end

if ~isempty(uldpos)
    Results.Containers.Mass = sum(masspos);
    Results.Containers.CG = masspos'*uldpos/sum(masspos);
else
    Results = struct;
end