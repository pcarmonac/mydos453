This 4.50 source code is a different deal than any that 
have come before it.  This set of files is designed to 
assemble as one large 'MDOSDUP.OBJ' file using all of the 
source code at once.  This will prevent any tables from 
being mislocated between the normal two assembly creation 
process for making MyDOS versions as has been the way in 
the past.

If one were to remove five bytes of no consequence in low 
dos.sys for example, in the past, the rest of dos.sys and 
dup.sys would look in the wrong place by five bytes for 
everything above those missing five bytes.  With the new 
method of assembly, the missing five bytes don't matter - 
all of dos.sys and dup.sys still know where each table is 
exactly.  The only issue then becomes one of 'I hope those 
missing five bytes weren't important!'

I also rewrote the BUILD program to reflect the change as 
it only will load one file named MDOSDUP.OBJ now.  You will 
get a chance to view loading address and will be prompted 
to enter the new MyDOS with one press of START.

3/17/2003
Lee