function[]=postproc(lattice,geo,ref);
settings=config('startup');
questions(8)
quest=input('Enter type of plot: ');
            if isempty(quest)
      			quest=0;
      			terror(9)
   				end
switch(quest)
case 1
   close all
   
case 2
    if geo.nwing==0          %avoid crash if geometry is empty
        terror(3)
        return
    end
   geometryplot(lattice,geo,ref);
   
case 3
   resultplot(1);
   
case 4
   resultplot(2);
   
case 5
   resultplot(3);
   
case 6
   resultplot(4);
   
case 7
   resultplot(5);
   
case 8
   resultplot(6);
   
case 9
   resultplot(7);
   
case 10
   resultplot(8);
   
case 11
    resultplot(9)
    
case 12
    resultplot(10)
case 13
     definitions;    

    case 14
        cd(settings.odir)
        ls
        cd(settings.hdir)
        disp(' ');
        %try
           JID=input('Which JID do to export?: ','s');
           fname=input('Which filename to save to?: ','s');
           void=texport(JID,fname);
        %end
       
        
case 0
    

    
otherwise
    return   
end


