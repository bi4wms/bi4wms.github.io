---
title: "KiCad Tutorial 2026: Design Schematics, Build PCBs, and Generate Gerber Files Like a Pro"
description: "A complete KiCad workflow from schematic capture and PCB layout to Gerber generation for manufacturing."
date: 2026-04-03 10:40:10 +0800
categories: [Tutorial, KiCad]
tags: [KiCad, Pcb-design, Schematic, Gerber]
layout: post
toc: true
comments: true
image: /assets/img/kicad.png
---


## Part 1: Schematic Design

### 1.1 Create a New Project
![](/assets/img/postimg/tutorial/howtousekicad/1.png){: w="700" h="400" }

### 1.2 Open Schematic Design
![](/assets/img/postimg/tutorial/howtousekicad/2.png){: w="700" h="400" }

### 1.3 Double-click to Open the Schematic  
By default, this opens the root schematic page.
![](/assets/img/postimg/tutorial/howtousekicad/3.png){: w="700" h="400" }

### 1.4 Use Hierarchical Schematic Structure  
The root directory mainly defines the overall logical relationships.
![](/assets/img/postimg/tutorial/howtousekicad/4.png){: w="700" h="400" }

### 1.5 Create Hierarchical Schematics  
Assign meaningful names to hierarchical schematic sheets.
![](/assets/img/postimg/tutorial/howtousekicad/5.png){: w="700" h="400" }

### 1.6 Enter Specific Sheets  
Select components and begin drawing the schematic.
![](/assets/img/postimg/tutorial/howtousekicad/6.png){: w="700" h="400" }

### 1.7 Configure Display Settings  
Adjust page view, cursor, and display preferences.
![](/assets/img/postimg/tutorial/howtousekicad/7.png){: w="700" h="400" }

### 1.8 Draw Schematic Symbols  
Use and modify existing symbols as needed.
![](/assets/img/postimg/tutorial/howtousekicad/8.png){: w="700" h="400" }

### 1.9 Create a Schematic Library  
Manage custom schematic symbols efficiently.
![](/assets/img/postimg/tutorial/howtousekicad/9.png){: w="700" h="400" }

### 1.10 Save Symbols to Your Library  
Store completed symbols in your custom library for reuse.
![](/assets/img/postimg/tutorial/howtousekicad/10.png){: w="700" h="400" }

### 1.11 Complete the Schematic Framework
![](/assets/img/postimg/tutorial/howtousekicad/11.png){: w="700" h="400" }

---

## Part 2: Schematic Refinement and Adjustment

### 2.1 Assign Reference Designators by Page Number
![](/assets/img/postimg/tutorial/howtousekicad/2.1.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/2.1-2.png){: w="700" h="400" }

### 2.2 Run DRC (Design Rule Check)
![](/assets/img/postimg/tutorial/howtousekicad/2.2.png){: w="700" h="400" }

### 2.3 Use Net Labels in Schematics 
![](/assets/img/postimg/tutorial/howtousekicad/2.3.png){: w="700" h="400" }

#### 2.3.1 Place Hierarchical Labels Across Different Sheets  
![](/assets/img/postimg/tutorial/howtousekicad/2.3.1.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/2.3.1-2.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/2.3.1-3.png){: w="700" h="400" }

#### 2.3.2 Synchronize Pins and Labels in Root Sheet,Connect hierarchical labels properly.
![](/assets/img/postimg/tutorial/howtousekicad/2.3.2-1.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/2.3.2-2.png){: w="700" h="400" }

#### 2.3.3 Connect All Hierarchical Labels in Root Sheet  
![](/assets/img/postimg/tutorial/howtousekicad/2.3.3-1.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/2.3.3-2.png){: w="700" h="400" }

### 2.4 Edit Symbol Properties  

#### 2.4.1 Modify Symbol Attributes,Adjust properties based on requirements.
![](/assets/img/postimg/tutorial/howtousekicad/2.4.1.png){: w="700" h="400" }

#### 2.4.2 Update Library and Synchronize Changes  
![](/assets/img/postimg/tutorial/howtousekicad/2.4.2.png){: w="700" h="400" }

---

## Part 3: Preparation Before Importing to PCB

### 3.1 Perform DRC Check, Ensure no errors; review warnings for PCB impact.
![](/assets/img/postimg/tutorial/howtousekicad/3.1.png){: w="700" h="400" }

### 3.2 Assign PCB Footprints to Symbols  
- Verify page by page
![](/assets/img/postimg/tutorial/howtousekicad/3.2.png){: w="700" h="400" }  
- Select footprints from libraries
![](/assets/img/postimg/tutorial/howtousekicad/3.2-2.png){: w="700" h="400" }
- Modify individual symbol footprints if needed
![](/assets/img/postimg/tutorial/howtousekicad/3.2-3.png){: w="700" h="400" }
- Ensure all symbols have correct footprints
![](/assets/img/postimg/tutorial/howtousekicad/3.2-4.png){: w="700" h="400" }

### 3.3 Import Symbols and Connectivity into PCB  
![](/assets/img/postimg/tutorial/howtousekicad/3.3.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/3.3-2.png){: w="700" h="400" }

### 3.4 Import Components into PCB
![](/assets/img/postimg/tutorial/howtousekicad/3.4.png){: w="700" h="400" }

### 3.5 Configure PCB Layer Stack  
![](/assets/img/postimg/tutorial/howtousekicad/3.5.png){: w="700" h="400" }


---

## Part 4: Useful Tools in PCB Design

### 4.1 Add Dimension Annotations  
![](/assets/img/postimg/tutorial/howtousekicad/4.1.png){: w="700" h="400" }

### 4.2 Align Components  
![](/assets/img/postimg/tutorial/howtousekicad/4.2.png){: w="700" h="400" }


### 4.3 Chamfer Board Outline
![](/assets/img/postimg/tutorial/howtousekicad/4.3.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/4.3-2.png){: w="700" h="400" }



### 4.4 Show/Hide Net Connections  
![](/assets/img/postimg/tutorial/howtousekicad/4.4.png){: w="700" h="400" }


### 4.5 Hide Reference Designators in 3D View  
![](/assets/img/postimg/tutorial/howtousekicad/4.5.png){: w="700" h="400" }


### 4.6 Define Routing Rules
![](/assets/img/postimg/tutorial/howtousekicad/4.6.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/4.6-2.png){: w="700" h="400" }



### 4.7 Set 50 Ohm Impedance Traces  
![](/assets/img/postimg/tutorial/howtousekicad/4.7.png){: w="700" h="400" }


### 4.8 Adjust Trace Width During Routing,Shortcut key: "E"

![](/assets/img/postimg/tutorial/howtousekicad/4.8.png){: w="700" h="400" }



### 4.9 Hide Specific Net Ratsnest Lines  

![](/assets/img/postimg/tutorial/howtousekicad/4.9.png){: w="700" h="400" }


### 4.10 Highlight Nets  

![](/assets/img/postimg/tutorial/howtousekicad/4.10.png){: w="700" h="400" }

### 4.11 Hide Silkscreen Reference Designators 

![](/assets/img/postimg/tutorial/howtousekicad/4.11.png){: w="700" h="400" }


### 4.12 Length Matching Routing,Use the length tuning tool.

![](/assets/img/postimg/tutorial/howtousekicad/4.12.png){: w="700" h="400" }


### 4.13 Batch Modify Via Sizes  
- Select the region

![](/assets/img/postimg/tutorial/howtousekicad/4.13.png){: w="700" h="400" }

- Modify via parameters

![](/assets/img/postimg/tutorial/howtousekicad/4.13-2.png){: w="700" h="400" }

![](/assets/img/postimg/tutorial/howtousekicad/4.13-2.png){: w="700" h="400" }



### 4.14 Set Copper Pour Nets  

![](/assets/img/postimg/tutorial/howtousekicad/4.14.png){: w="700" h="400" }


---

## Part 5: Generate PCB Manufacturing Data

### 5.1 Perform Final DRC Check  

![](/assets/img/postimg/tutorial/howtousekicad/5.1.png){: w="700" h="400" }

### 5.2 Generate Gerber Files  

![](/assets/img/postimg/tutorial/howtousekicad/5.2.png){: w="700" h="400" }

Select file save location.
![](/assets/img/postimg/tutorial/howtousekicad/5.2-2.png){: w="700" h="400" }

### 5.3 Generate Drill Files  

![](/assets/img/postimg/tutorial/howtousekicad/5.3.png){: w="700" h="400" }

Save in the same location as Gerber files.

![](/assets/img/postimg/tutorial/howtousekicad/5.3-2.png){: w="700" h="400" }

### 5.4 Use KiCad Gerber Viewer Verify generated files.  
![](/assets/img/postimg/tutorial/howtousekicad/5.4.png){: w="700" h="400" }


### 5.5 Generate Position (Pick-and-Place) Files  
![](/assets/img/postimg/tutorial/howtousekicad/5.5.png){: w="700" h="400" }

Choose save path.
![](/assets/img/postimg/tutorial/howtousekicad/5.5-2.png){: w="700" h="400" }

### 5.6 Generate BOM (Bill of Materials)  
![](/assets/img/postimg/tutorial/howtousekicad/5.6.png){: w="700" h="400" }

OK, all done!
