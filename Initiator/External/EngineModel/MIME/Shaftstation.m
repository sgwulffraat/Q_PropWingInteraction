classdef Shaftstation < handle & matlab.mixin.Copyable
    %% N.B. specific gas constant currently hardcoded for dry air!
	properties
		name;       % Station name
		number;     % Station number, equal to stage Station number
		power;      % [W] Power
        direction;  % 1= power transferred to the Shaft, -1= power taken from the Shaft
        x_loc;      % [m] Location in x (axial) direction of aft- or foremost station (for resp compressor and turbine)
        flowstation;% Corresponding flow station number
        Flow;       % Flow number of corresponding flow station
        rpm_lim;    % [rev/min] Maximum allowable RPM for this component
        offDesign;  % Array containing offDesign structures
	end
	methods

		function obj = Shaftstation(name, number, power, direction, flowstation, Flow)
			obj.name=name;
			obj.number=number;
			obj.power=power;
			obj.direction=direction;
            obj.flowstation = flowstation;
            obj.Flow = Flow;
		end

	end
end