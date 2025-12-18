function CollectDeltas()

cd ..
cd ..
cd Data
cd 'Initiator Aero Results'
cd  'Propeller size phi02'

dirlst = dir;


idx = 0;
for x = 1:length(dirlst)
    if contains(dirlst(x).name, 'converged')
        idx = idx +1;
        C = load(dirlst(x).name);
        
        % collect data req
        obj = C.C;
        Output.Name = obj.Aircraft.Name;
        if isfield(obj.Inputs.Class1Hybrid, 'Deltas')
            
     
        
        Deltas = obj.Inputs.Class1Hybrid.Deltas;%obj.getModuleResults('AeroPropulsiveDeltas
        
        Class1 = obj.getModuleResults('Class1Hybrid');
        %CLios = Class1.HarmonicMission.hybridData.MA.cr.aero.CLiso;
        %CL = Class1.HarmonicMission.hybridData.MA.cr.aero.CL;
        %surrdCL = mean(CL-CLios, 'omitnan');
        surrdCL = Class1.HEPDesign.AEROdes.minWS.cr.dCL;
        
        %CDios = Class1.HarmonicMission.hybridData.MA.cr.aero.CDiso;
        %CD = Class1.HarmonicMission.hybridData.MA.cr.aero.CD;
        %surrdCD = mean(CD-CDios, 'omitnan');
        surrdCD = Class1.HEPDesign.AEROdes.minWS.cr.dCDi;
        
        DCL = obj.Results.AeroPropulsiveDeltas.dCL;
        DCD = obj.Results.AeroPropulsiveDeltas.dCD;
        
        Output.dCL = Deltas.dCL;
        Output.dCD = Deltas.dCD;
        Output.surrdCL = surrdCL;
        Output.surrdCD = surrdCD;
        
        Outputs(idx) = Output;
        end
    end
    
end
cd ..
cd ..
cd ..
cd Matlab
cd 'Post Processing AC Level'


%keyboard to pause before writing, in case there's an error in the output
%structure
%keyboard
writetable(struct2table(Outputs),'DeltaspropsizeOutputs.xlsx');

figure()
hold on
db = [0.1, 0.125, 0.15, 0.175, 0.2, 0.225, 0.25, 0.275];
scatter(db, [Outputs.dCL]./0.01)
scatter(db, [Outputs.dCD]./0.0001)

end