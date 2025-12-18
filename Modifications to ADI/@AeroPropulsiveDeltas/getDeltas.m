function  getDeltas(obj)
dCL = obj.Results.full.CL_wing - obj.Results.clean.CL_wing;
obj.Results.dCL = dCL;

dCD = obj.Results.full.CD_wing - obj.Results.clean.CD_wing;
obj.Results.dCD = dCD;

end