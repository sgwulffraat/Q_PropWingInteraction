function run(obj)
%RUN Run method of the DFDC module

% Nick van den Dungen (2016)

%% Geometry Definition
% Convert the engine geometry to input which is required for DFDC
[DFDCgeometry] = getDFDCgeometry(obj);       

%% Get propeller polars data
% Get Propeller Polars
PropellerPolars = obj.Controller.AnalysisModules.PropellerModel.PropellerPolars;
% Get Propelelr interpolated Polars (depends on free stream conditions)
obj.Input.PolarsDataInterpolated = PropellerModel.InterpolatePolarsData(obj, PropellerPolars, DFDCgeometry.propeller, obj.Input.Altitude, obj.Input.Airspeed);

%% Run DFDC
% Save results in main <obj>
[obj.Results] = runDFDC(obj, DFDCgeometry);
 
%% 
run@AnalysisModule(obj);

end

