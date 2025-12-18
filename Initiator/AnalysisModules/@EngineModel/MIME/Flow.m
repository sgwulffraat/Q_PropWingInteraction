classdef Flow < handle & matlab.mixin.Copyable
	properties
		number;                     % Flow number (core Flow = 1, increasing outward, 99=bleed Flow)
		name;                       % Flow name
		stations;                   % Array of Station objects
        leakage=1;                  % Represents massflow loss factor (only used in bleed Flow)
        hasAmbient=false;           % Set to true if Flow contains an ambient Station
        overpressure_factor = 1;    % Multiplication factor for bleed air required pressures to represent e.g. ducting losses
        overpressure_add = 0;       % Additional contribution in Pa for bleed air required pressures to represent e.g. ducting losses
        bleedmethod = 'last';       % Either search for optimum bleed air source ('best') or just source from final HPC stage ('last')
	end
	methods
		function obj = Flow(name, number, stations)
			obj.name = name;
			obj.number = number;
            obj.stations = stations;
        end
        
        function [obj, bleed_error, error_mag] = calcBleed(obj)
            %% Initialise error magnitude variable
            error_mag   = 0;
            error_rel   = 0;
            mdot_bleed  = zeros(length(obj.stations),1);
            switch obj.bleedmethod
                case 'last'
                    bleedsource = [];
%                     for i=1:length(obj.stations)
%                         if obj.stations(i).bleed_dir == 1 && obj.stations(i).number==3
%                             bleedsource = i;
%                             break
%                         end
%                     end
                    if isempty(bleedsource)
                        for i=1:length(obj.stations)
                            if obj.stations(i).bleed_dir == 1 && (isempty(bleedsource) || obj.stations(i).total.p > obj.stations(bleedsource).total.p)
                                bleedsource = i;
                            end
                        end
                    end
            end
            %% Start checking all stations
            for i=1:length(obj.stations)
                %% For stations with bleed air demand which is non-zero...
                if obj.stations(i).bleed_dir == -1 && ( ~isempty(obj.stations(i).mdot) && (obj.stations(i).mdot >= 1e-10) )
                    %% Initialise the found best supplier vector...
                    found_opt = [inf, 0];
                    %% And start looking for ...
                    for j=1:length(obj.stations)
                        if obj.stations(j).bleed_dir == 1 ... % Suppliers of bleed air with...
                                && obj.stations(j).total.p >= (obj.overpressure_factor*obj.stations(i).total.p + obj.overpressure_add) ... % An equal or higher pressure to what is required
                                && obj.stations(j).total.p < found_opt(1) % And a lower pressure than the previously found one
                            found_opt = [obj.stations(j).total.p, j];   % When found, write this to the found optimum vector
                        end
                            
                    end
                    %% Finally, add the bleed massflow to any already present bleed air requirements
                    if found_opt(2) ~=0
                        mdot_bleed(found_opt(2)) = mdot_bleed(found_opt(2)) + obj.stations(i).mdot;
                        total = obj.stations(i).total;
                        switch obj.bleedmethod
                            case 'best'
                                total.T = obj.stations(found_opt(2)).total.T;
                                updateMassFrac(obj.stations(i), obj.stations(found_opt(2)).MassFrac);
                            case 'last'
                                total.T = obj.stations(bleedsource).total.T;
                                updateMassFrac(obj.stations(i), obj.stations(bleedsource).MassFrac);
                        end
                        updateTotal(obj.stations(i), total);
                        
%                         obj.stations(i).total.T = obj.stations(found_opt(2)).total.T;
%                         obj.stations(i).MassFrac = obj.stations(found_opt(2)).MassFrac;
                    end
                    
                    
                end
            end    
            %% Write the found bleed air requirements for each Station to the appropriate Station
            switch obj.bleedmethod
                case 'best'
                    for i=1:length(obj.stations)
                        if obj.stations(i).bleed_dir == 1 && mdot_bleed(i) ~=0  % Only look at bleed air supply stations
                            error_mag(i) = (mdot_bleed(i)  - obj.stations(i).mdot);    % Set error magnitude to change wrt old situation
                            error_rel(i) = (mdot_bleed(i)  - obj.stations(i).mdot)/mdot_bleed(i);    % Set relative error to perunage of change wrt old situation
%                             obj.stations(i).mdot = mdot_bleed(i);   % Write new bleed air requirements
                            updatemdot(obj.stations(i), mdot_bleed(i));
                        elseif obj.stations(i).bleed_dir == 1 && mdot_bleed(i) == 0
                            updatemdot(obj.stations(i), mdot_bleed(i));
                        end
                    end
                case 'last'
                    for i=1:length(obj.stations)
%                         if obj.stations(i).bleed_dir == 1 && obj.stations(i).number==3
                        if obj.stations(i).bleed_dir == 1 && i == bleedsource
                            if isempty(obj.stations(i).mdot)
                                updatemdot(obj.stations(i), 0);
                            end
                            error_mag(i) = (sum(mdot_bleed)  - obj.stations(i).mdot);    % Set error magnitude to change wrt old situation
                            error_rel(i) = (sum(mdot_bleed)  - obj.stations(i).mdot)/sum(mdot_bleed);    % Set relative error to perunage of change wrt old situation
%                             obj.stations(i).mdot = sum(mdot_bleed);   % Write new bleed air requirements
                            newbleedmdot = sum(mdot_bleed);
%                             newbleedmdot = 0.5 * (sum(mdot_bleed) + obj.stations(i).mdot);
                            updatemdot(obj.stations(i), newbleedmdot);
%                         elseif obj.stations(i).bleed_dir == 1 && mdot_bleed(i) == 0
                        elseif obj.stations(i).bleed_dir == 1
%                             updatemdot(obj.stations(i), mdot_bleed(i));
                            updatemdot(obj.stations(i), 0);
                        end
                    end
            end
            

%             bleed_error = max(abs(error_mag));
            if max(abs(error_mag)) > 0.001
                bleed_error = max(abs(error_rel)); % Only look at relative error if the absolute error is larger than 1g/s
            else
                bleed_error = max(abs(error_mag));
            end
%             display(['Bleed mass flow is ' num2str(sum(mdot_bleed)) 'kg/s' ])
        end
        
        function addStation(obj, station)
            %% Function to add a new station to the ``stations'' array
            obj.stations = [obj.stations, station];
        end
	end
end
