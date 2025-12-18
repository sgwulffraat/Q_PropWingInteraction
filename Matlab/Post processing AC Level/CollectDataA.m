function CollectDataA()
close all
cd ..
cd ..
cd Data
cd 'Initiator Aero Results' ;%'Initiator Aero Results'
cd  'Propeller size phi01' % specify
cd 'Data/Output'
dirlst = dir;
cd ..
cd ..

idx = 0;
for x = 1:length(dirlst)
    cd 'Data/Output'
    if contains(dirlst(x).name, 'converged')
        
        idx = idx +1;
        C = load(dirlst(x).name);
        name = C.C.Aircraft.Name;
        cd ..
        cd Figures
        obj.Controller = C.C;
        a = C.C.Aircraft;
        obj.Aircraft = a;
        Output.aircraft = name;
        open([name  '/Drag Breakdown.fig']);
        get(0,'Children');
        figure(26)
        copyobj(allchild(1),26);
        clf(1);
        Output = CollectData(obj,name);
        
        Deltas = C.C.Results.AeroPropulsiveDeltas;%C.C.Inputs.Class1Hybrid.Deltas;
        Output.dCL_AP = Deltas.dCL;
        Output.dCD_AP = Deltas.dCD;
        Output.CL = Output.cr_CL_iso + Deltas.dCL;
        Output.CD = Output.cr_CD_iso + Deltas.dCD;
        Output.LD = Output.CL/Output.CD;

        %Output.getModuleResults('Class1WeightEstimation');
        
        Outputs(idx) = Output;
        close all
    end
        cd ..
        cd ..
        
end

  writetable(struct2table(Outputs),'CollectedOutputs.xlsx');
cd ..
cd ..
cd .. 
cd 'Matlab/Post processing'


end

