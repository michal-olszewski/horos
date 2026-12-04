/*=========================================================================
 This file is part of the Horos Project (www.horosproject.org)
 
 Horos is free software: you can redistribute it and/or modify
 it under the terms of the GNU Lesser General Public License as published by
 the Free Software Foundation,  version 3 of the License.
 
 The Horos Project was based originally upon the OsiriX Project which at the time of
 the code fork was licensed as a LGPL project.  However, not all of the the source-code
 was properly documented and file headers were not all updated with the appropriate
 license terms. The Horos Project, originally was licensed under the  GNU GPL license.
 However, contributors to the software since that time have agreed to modify the license
 to the GNU LGPL in order to be conform to the changes previously made to the
 OsiriX Project.
 
 Horos is distributed in the hope that it will be useful, but
 WITHOUT ANY WARRANTY EXPRESS OR IMPLIED, INCLUDING ANY WARRANTY OF
 MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE OR USE.  See the
 GNU Lesser General Public License for more details.
 
 You should have received a copy of the GNU Lesser General Public License
 along with Horos.  If not, see http://www.gnu.org/licenses/lgpl.html
 
 Prior versions of this file were published by the OsiriX team pursuant to
 the below notice and licensing protocol.
 ============================================================================
 Program:   OsiriX
  Copyright (c) OsiriX Team
  All rights reserved.
  Distributed under GNU - LGPL
  
  See http://www.osirix-viewer.com/copyright.html for details.
     This software is distributed WITHOUT ANY WARRANTY; without even
     the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR
     PURPOSE.
 ============================================================================*/

#import "OsiriXToolbar.h"
#import "ViewerController.h"
#import "ToolbarPanel.h"
#import "NSWindow+N2.h"
#import "NSView+N2.h"
#import "NSImage+OsiriX.h"
#import <objc/runtime.h>
#import <math.h>

const CGFloat HorosToolbarIconMaxDimension = 32.0;
static const CGFloat HorosSingleDropdownExtraWidth = 12.0;
static const void *HorosToolbarConstraintsKey = &HorosToolbarConstraintsKey;
static const void *HorosToolbarOriginalMetricsKey = &HorosToolbarOriginalMetricsKey;
static const void *HorosToolbarNormalizedSubviewsKey = &HorosToolbarNormalizedSubviewsKey;

@interface HorosToolbarOriginalMetrics : NSObject
@property (nonatomic, assign) CGFloat minWidth;
@property (nonatomic, assign) CGFloat maxWidth;
@property (nonatomic, assign) CGFloat height;
@end

@implementation HorosToolbarOriginalMetrics
@end

@interface HorosToolbarCustomViewWrapper : NSView
@end

@implementation HorosToolbarCustomViewWrapper

- (void)setRecursiveEnabled:(BOOL)enabled
{
	NSView *content = [[self subviews] firstObject];
	if ([content respondsToSelector:@selector(setRecursiveEnabled:)])
		[(id)content setRecursiveEnabled:enabled];
}

- (NSImage *)screenshotByCreatingPDF
{
	NSView *content = [[self subviews] firstObject];
	if ([content respondsToSelector:@selector(screenshotByCreatingPDF)])
		return [(id)content screenshotByCreatingPDF];
	return [super screenshotByCreatingPDF];
}

@end

static void HorosScaleImageViewAndMenuItems(NSView *view, NSMutableArray<NSPopUpButton *> *popups, BOOL *hasDenseControls)
{
	if ([view isKindOfClass:[NSPopUpButton class]])
	{
		NSPopUpButton *pb = (NSPopUpButton *)view;
		[popups addObject:pb];
	}
	else if ([view isKindOfClass:[NSSlider class]] ||
			 [view isKindOfClass:[NSMatrix class]] ||
			 [view isKindOfClass:[NSSearchField class]] ||
			 [view isKindOfClass:[NSSegmentedControl class]])
	{
		*hasDenseControls = YES;
	}
	else if ([view isKindOfClass:[NSImageView class]])
	{
		NSImageView *iv = (NSImageView *)view;
		NSImage *img = [iv image];
		if (img)
		{
			NSImage *scaled = [img horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension];
			if (scaled != img)
				[iv setImage:scaled];
		}
	}

	for (NSView *sub in [view subviews])
		HorosScaleImageViewAndMenuItems(sub, popups, hasDenseControls);
}

static CGFloat HorosNormalizeToolbarSubviews(NSView *root, CGFloat origWidth, CGFloat origHeight)
{
	NSNumber *alreadyDone = objc_getAssociatedObject(root, HorosToolbarNormalizedSubviewsKey);
	if (alreadyDone != nil)
		return [alreadyDone doubleValue];

	NSMutableArray<NSPopUpButton *> *popups = [NSMutableArray array];
	BOOL hasDenseControls = NO;
	HorosScaleImageViewAndMenuItems(root, popups, &hasDenseControls);

	for (NSPopUpButton *pb in popups)
	{
		// Outer Liquid Glass platter provides the border; inner button borders clip or dim inside the pill.
		[pb setBordered:NO];

		NSImage *btnImage = [pb image];
		if (btnImage)
		{
			NSImage *scaled = [btnImage horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension];
			if (scaled != btnImage)
				[pb setImage:scaled];
		}
		for (NSMenuItem *mi in [[pb menu] itemArray])
		{
			NSImage *miImage = [mi image];
			if (miImage)
			{
				NSImage *scaled = [miImage horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension];
				if (scaled != miImage)
					[mi setImage:scaled];
			}
		}
	}

	CGFloat extraWidth = 0.0;
	if (!hasDenseControls && popups.count == 1 && origHeight <= 36.0 && origWidth >= 80.0)
	{
		NSPopUpButton *pb = popups.firstObject;
		if ([pb imagePosition] != NSImageOnly)
		{
			extraWidth = HorosSingleDropdownExtraWidth;
			if ([pb translatesAutoresizingMaskIntoConstraints])
			{
				[pb setAutoresizingMask:([pb autoresizingMask] | NSViewWidthSizable)];
			}
			else
			{
				for (NSLayoutConstraint *c in [pb constraints])
				{
					if (c.firstItem == pb && c.secondItem == nil && c.firstAttribute == NSLayoutAttributeWidth && c.relation == NSLayoutRelationEqual)
						c.constant += extraWidth;
				}
			}
		}
	}

	objc_setAssociatedObject(root, HorosToolbarNormalizedSubviewsKey, @(extraWidth), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	return extraWidth;
}

@implementation OsiriXToolbar

+ (void)normalizeToolbarItem:(NSToolbarItem *)item
{
	if (!item || item.view != nil)
		return;

	NSImage *image = item.image;
	if (!image)
		return;

	NSImage *scaled = [image horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension];
	if (scaled != image)
		[item setImage:scaled];
}

+ (void)setScaledImage:(NSImage *)image forToolbarItem:(NSToolbarItem *)item
{
	if (!item)
		return;

	[item setImage:[image horos_imageScaledToMaxDimension:HorosToolbarIconMaxDimension]];
}

+ (NSView *)unwrappedCustomViewForToolbarItem:(NSToolbarItem *)item
{
	NSView *view = [item view];
	if ([view isKindOfClass:[HorosToolbarCustomViewWrapper class]])
		return [[view subviews] firstObject];
	return view;
}

+ (void)configureCustomView:(NSView *)view forToolbarItem:(NSToolbarItem *)item
{
	if (!view)
		return;

	NSRect frame = [view frame];
	[self configureCustomView:view
			   forToolbarItem:item
					 minWidth:NSWidth(frame)
					 maxWidth:NSWidth(frame)
					   height:NSHeight(frame)];
}

+ (void)configureCustomView:(NSView *)view
			 forToolbarItem:(NSToolbarItem *)item
				   minWidth:(CGFloat)minWidth
				   maxWidth:(CGFloat)maxWidth
					 height:(CGFloat)height
{
	if (!view || !item)
		return;

	HorosToolbarOriginalMetrics *metrics = objc_getAssociatedObject(view, HorosToolbarOriginalMetricsKey);
	if (!metrics)
	{
		if (maxWidth < minWidth)
			maxWidth = minWidth;
		metrics = [[[HorosToolbarOriginalMetrics alloc] init] autorelease];
		metrics.minWidth = minWidth;
		metrics.maxWidth = maxWidth;
		metrics.height = height;
		objc_setAssociatedObject(view, HorosToolbarOriginalMetricsKey, metrics, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	}

	CGFloat origMinW = metrics.minWidth;
	CGFloat origMaxW = metrics.maxWidth;
	CGFloat origH = metrics.height;

	if (origMinW <= 0.0 || origH <= 0.0)
	{
		[item setView:view];
		return;
	}

	CGFloat extraWidth = HorosNormalizeToolbarSubviews(view, origMinW, origH);
	CGFloat targetMinW = origMinW + extraWidth;
	CGFloat targetMaxW = origMaxW + extraWidth;

	CGFloat padX = (origH > 36.0) ? 14.0 : 12.0;
	CGFloat padY = (origH >= 52.0) ? 0.0 : ((origH > 36.0) ? 2.0 : 3.0);

	NSArray *previous = objc_getAssociatedObject(view, HorosToolbarConstraintsKey);
	if (previous.count > 0)
		[NSLayoutConstraint deactivateConstraints:previous];

	HorosToolbarCustomViewWrapper *wrapper = nil;
	if ([[view superview] isKindOfClass:[HorosToolbarCustomViewWrapper class]] && [[view superview] window] == nil)
	{
		wrapper = (HorosToolbarCustomViewWrapper *)[view superview];
		NSArray *prevWrapper = objc_getAssociatedObject(wrapper, HorosToolbarConstraintsKey);
		if (prevWrapper.count > 0)
			[NSLayoutConstraint deactivateConstraints:prevWrapper];
	}
	else
	{
		wrapper = [[[HorosToolbarCustomViewWrapper alloc] initWithFrame:NSMakeRect(0.0, 0.0, targetMinW + 2.0 * padX, origH + 2.0 * padY)] autorelease];
		[wrapper setAutoresizesSubviews:YES];
		[view setTranslatesAutoresizingMaskIntoConstraints:NO];
		[wrapper addSubview:view];
	}

	[wrapper setTranslatesAutoresizingMaskIntoConstraints:NO];
	[view setTranslatesAutoresizingMaskIntoConstraints:NO];

	NSMutableArray *viewConstraints = [NSMutableArray arrayWithCapacity:4];
	[viewConstraints addObject:[[view leadingAnchor] constraintEqualToAnchor:[wrapper leadingAnchor] constant:padX]];
	[viewConstraints addObject:[[view trailingAnchor] constraintEqualToAnchor:[wrapper trailingAnchor] constant:-padX]];
	[viewConstraints addObject:[[view centerYAnchor] constraintEqualToAnchor:[wrapper centerYAnchor]]];
	[viewConstraints addObject:[[view heightAnchor] constraintEqualToConstant:origH]];

	NSMutableArray *wrapperConstraints = [NSMutableArray arrayWithCapacity:3];
	if (fabs(targetMaxW - targetMinW) < 0.5)
	{
		[wrapperConstraints addObject:[[wrapper widthAnchor] constraintEqualToConstant:targetMinW + 2.0 * padX]];
	}
	else
	{
		[wrapperConstraints addObject:[[wrapper widthAnchor] constraintGreaterThanOrEqualToConstant:targetMinW + 2.0 * padX]];
		[wrapperConstraints addObject:[[wrapper widthAnchor] constraintLessThanOrEqualToConstant:targetMaxW + 2.0 * padX]];
	}
	[wrapperConstraints addObject:[[wrapper heightAnchor] constraintEqualToConstant:origH + 2.0 * padY]];

	[NSLayoutConstraint activateConstraints:viewConstraints];
	[NSLayoutConstraint activateConstraints:wrapperConstraints];

	objc_setAssociatedObject(view, HorosToolbarConstraintsKey, viewConstraints, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
	objc_setAssociatedObject(wrapper, HorosToolbarConstraintsKey, wrapperConstraints, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

	[item setView:wrapper];
}

- (void)runCustomizationPalette:(id)sender
{
	[super runCustomizationPalette: sender];
}

@end
