function run(obj)
%% Function Description
% This function gets the airfoil polars of the propeller. The polars are
% either already existing, or they are made with XFOIL.

% This funtion should only be run once at the beginning of the entire
% program. 

% Nick van den Dungen (2016)

%% Propeller Input

% Get the engine parts from the main object
EngineParts = obj.Aircraft.findPart('Engine',true);
% Get the engine object. It is assumed that all engines are the same, so
% therefore take the first engine object
E = EngineParts{1};
EngineCount = length(EngineParts);

% Propeller boject
propeller = E.Fan;

Nsections   = length(E.Fan.RadialPositions);  

%% Allocate Polar fields in Results struct
PropellerPolars.Polars2D               = [];       % 2D airfoil polars
PropellerPolars.PolarsDataFitted       = [];       % Fitted polars data, suitable for XROTOR and DFDC
PropellerPolars.PolarsDataInterpolated = [];       % Fitted polar data interpolated based on local Re numbers
PropellerPolars.PolarsInterpolated     = [];       % Fitted interpolated polars, based on local Re numbers

%% Check if Polars exist
% NOTE that these should be the non-corrected polars, which are only made
% for a certian Reynolds number. 

% Check if 2D polars exist
if exist(strcat(['Data/PropellerDB/', num2str(propeller.Name), '/Polars2D'])) ~= 0
    disp(['Loading propeller 2D airfoil polars...'])
    % Load polars
    cd(strcat(['Data/PropellerDB/', num2str(propeller.Name), '/Polars2D']));
    load('Polars2D');
    cd('../../../../');
    % Save 2D Polars to Results struct
    PropellerPolars.Polars2D = Polars2D;
else
    Polars2D = [];
end

% Check if fitted polar data exist
if exist(strcat(['Data/PropellerDB/', num2str(propeller.Name), '/PolarsFitted'])) ~= 0
    disp('Loading propeller FITTED airfoil data...')
    % Load polar data
    cd(strcat(['Data/PropellerDB/', num2str(propeller.Name), '/PolarsFitted']));
    load('PolarsDataFitted');
    cd('../../../../');
    PropellerPolars.PolarsDataFitted = PolarsDataFitted;
else
    PolarsDataFitted = [];
end
    
% Check if any polar exist
if isempty(PolarsDataFitted) && isempty(Polars2D) == 1
    disp(' ')
    warning('Propeller airfoil polars not found')
    % Check if airfoil coordinate files exist
    if exist(strcat([Directories.PropDir, 'Airfoils'])) == 0
        error('No airfoil polars/polarsdata/coordinates data found, give me data!');
    else
        % Make 2D airfoil polars with Xfoil
%         [Polars2D] = MakeAirfoilPolars(Results);
        % Store Polars2D in Results struct
%         propeller.Polars.Polars2D = Polars2D;
    end
end

%% Fit 2D Airfoil Polars

% If PolarsFitted is not existent, apply the fitting procedure written by
% Tomas Sinnige to the 2D airfoil Polars. 

% The fitting procedure also includes a correction for the radial stall
% delay.

if isempty(PolarsDataFitted) == 1
    % Determine how many polars are in the Polars2D struct. 
    % Each polar is run at a different Reynolds number
    ReFieldNames = fieldnames(Polars2D);
    nRe = length(ReFieldNames);
       
    % Display message and start timer
    tic
    disp('Running airfoil fitting procedure...')
    for i = 1:nRe
        
        % Determine Re per polar struct, at which is should be fitted
        % Since all airfoil sections in each Polar.Rexxxxxx struct are run
        % at the same Re, it is convenient to use the first section to get
        % the Re value.    
        SectionID = 'Section1';        
        ReFit = Polars2D.(ReFieldNames{i}).(SectionID).Re;
        
        % Get the Polar data from the struct corresponding to the Re value
        PolarsRe = Polars2D.(ReFieldNames{i});
               
        % Use fitting procedure written by Tomas Sinnige to smoothen the airfoil
        % polars, and to acquire polar characteristic data.                 
        [DataFitted] = FitAirfoilData(PolarsRe, Results, ReFit);
        
        % Add results to big struct
        PolarsDataFitted.(ReFieldNames{i}) = DataFitted;
    end
    toc
    
    % Add AirfoilDataFitted to Results struct
   PropellerPolars.PolarsDataFitted = PolarsDataFitted;
    
    % Save PolarFitted
    directory = strcat([obj.Dir.Propeller,'PolarsFitted/']);
    mkdir(directory);
    cd(directory)
    save('PolarsDataFitted','PolarsDataFitted')
    cd('../../../../')
end
           

%% Update propeller in <obj>
% Ensure that all engines get will be updated
for i = 1:EngineCount
    E = EngineParts{i};
    E.Fan.Polars = propeller.Polars;
end

%%

obj.PropellerPolars = PropellerPolars;

run@AnalysisModule(obj);


end

