function [alpha] = TPE331PowerLapse(rho,M,c)
%%% Description
% This function provides the power lapse of the (flat-rated) TPE331-10 
% turboshaft engine. Data is based on the chart provided in the Honeywell 
% brochure, taken from:
%  https://aerospace.honeywell.com/en/~/media/aerospace/files/ ...
%     brochures/n61-1491-000-000-tpe331-10turbopropengine-bro.pdf
%
% Input:
%   - rho: ambient density [kg/m3] (1D array)
%   - M: Mach number [-] (1D array)
%   - c: structure containing scalars which specify atmospheric conditions.
%       If c is not specified, ISA is assumed. 
%       - c.T_SL = ambient temperature at sea level [K]
%       - c.rho_SL = ambient density at sea level [kg/m3]
%       - c.p_SL = ambient pressure at sea level [Pa]
%
% Output:
%   - alpha: ratio between the maximum shaft power available in the 
%       specified flight condition and the maximum shaft power in sea-level 
%       static conditions [-]. This variable has the same size as rho and
%       M, which must have identical sizes.
%
%
%%% Reynard de Vries
%%% TU Delft
%%% First created: 19-08-19
%%% Last modified: 19-08-19


%% Check/assign operating conditions

% Atmospheric conditions: specify default values
T_SL = 288.15;  % [K]
p_SL = 101325;  % [Pa]
rho_SL = 1.225; % [kg/m3]
g = 9.81;       % [m/s2]

% Overwrite if specified in input structure
varnames = {'T_SL','p_SL','rho_SL','g'};
if isstruct(c) 
    for i = 1:length(varnames)
        if isfield(c,varnames{i})
            eval([varnames{i} ' = c.' varnames{i} ';'])
        end
    end
end

% Verify that input arrays are column or row vectors
if size(rho,1) == 1 && size(rho,2) >= 1
    isRow = 1; % Includes scalars
elseif size(rho,1) > 1 && size(rho,2) == 1
    isRow = 0;
else
    error('1D arrays must be used for engine power lapse')
end


%% Compute power lapse

% Altitude array to be queried
hArray = 0:500:15000;

% Determine h-rho relation
% Note that this function always returns a row vector
[~,~,~,rhoArray] = atmoslapse(hArray, g, 1.4, 287.0531, 0.0065, ...
                              11000, 20000, rho_SL, p_SL, T_SL);

% Transpose array to match size of input data
if isRow == 0
    rhoArray = rhoArray';
    hArray = hArray';
end 

% Interpolate to obtain flight altitude
h = interp1(rhoArray,hArray,rho);

% Verify altitude is within bounds of surrogate model
if any(h<0) || any(h>15000.1)
    error('Input altitude/density out of bounds of engine power-lapse model')
end

% Compute speed of sound at this altitude (faster than another interp1).
% Note that this function always returns a row vector
[~,a,~,~] = atmoslapse(h, g, 1.4, 287.0531, 0.0065, ...
                       11000, 20000, rho_SL, p_SL, T_SL);

% Transpose array to match size of input data
if isRow == 0
    a = a';
end  
                   
% Get velocity in [m/s]
v = M.*a;

% Verify velocity is within bounds of surrogate model
if any(v<0) || any(v>200.1)
    error('Input velocity/Mach number out of bounds of engine power-lapse model')
end

% Calculate maximum available shaft power [W] 
Ps = (-0.035189604175972 + ...
        0.147924401364634  *((v - 90.0277)/180.0554) + ...
        -0.857524794688380 *((h - 6400.8)/13716) + ...
        0.147503820716898  *((v - 90.0277)/180.0554).^2 + ...
        -0.129176672775507 *((v - 90.0277)/180.0554) .*((h - 6400.8)/13716) + ...
        0.163765283977824  *((h - 6400.8)/13716).^2) * ...
        7.5799732e5 + 4.913825725e5;

% The TPE331-10 is flat-rated to a maximum of 940 shp (701 kW). Other
% sources (e.g. Janes) say it is flat rated to 579 kW.
% Ps(Ps > 700958) = 700958;
Ps(Ps > 579000) = 579000;

% Maximum available power in SLS conditions: flat rating
Ps0 = 579000;

% Express as power lapse w.r.t. SLS
alpha = Ps/Ps0;


