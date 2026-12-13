
/**
 * OpenEmulator
 * Mac OS X Chooser View Controller
 * (C) 2009-2010 by Marc S. Ressl (mressl@umich.edu)
 * Released under the GPL
 *
 * Controls a template chooser view
 */

#import "TemplateChooserViewController.h"
#import "TemplateChooserItem.h"
#import "Document.h"

#define USER_TEMPLATES_GROUP @"My Templates"
#define SPLIT_VERT_MIN 128
#define SPLIT_VERT_MAX 256
#define SPLIT_HORIZ_MIN 108

#define EMULATION_PACKAGE_PATH_EXTENSION	@"emulation"
#define EMULATION_FILE_PATH_EXTENSION		@"xml"

#define ITEM_IDENTIFIER @"TemplateItem"
#define ITEM_WIDTH 108
#define ITEM_IMAGE_HEIGHT 64
#define ITEM_LABEL_HEIGHT 18

@protocol TemplateItemTarget

- (void)templateItemWasDoubleClicked;

@end

@interface TemplateItemView : NSView
{
    id <TemplateItemTarget> doubleClickTarget;
}

- (void)setDoubleClickTarget:(id <TemplateItemTarget>)target;

@end

@implementation TemplateItemView

- (void)setDoubleClickTarget:(id <TemplateItemTarget>)target
{
    doubleClickTarget = target;
}

- (void)mouseDown:(NSEvent *)theEvent
{
    // Let the collection view update the selection first
    [super mouseDown:theEvent];
    
    if ([theEvent clickCount] == 2)
        [doubleClickTarget templateItemWasDoubleClicked];
}

@end

@interface TemplateCollectionViewItem : NSCollectionViewItem
@end

@implementation TemplateCollectionViewItem

- (void)loadView
{
    NSRect frame = NSMakeRect(0, 0, ITEM_WIDTH, ITEM_IMAGE_HEIGHT + ITEM_LABEL_HEIGHT);
    [self setView:[[[TemplateItemView alloc] initWithFrame:frame] autorelease]];
    
    NSImageView *imageView;
    imageView = [[[NSImageView alloc] initWithFrame:
                  NSMakeRect(0, ITEM_LABEL_HEIGHT, ITEM_WIDTH, ITEM_IMAGE_HEIGHT)] autorelease];
    [imageView setImageScaling:NSImageScaleProportionallyDown];
    [imageView unregisterDraggedTypes];
    [[self view] addSubview:imageView];
    [self setImageView:imageView];
    
    NSTextField *textField = [NSTextField labelWithString:@""];
    [textField setFrame:NSMakeRect(0, 0, ITEM_WIDTH, ITEM_LABEL_HEIGHT - 2)];
    [textField setAlignment:NSTextAlignmentCenter];
    [textField setFont:[NSFont messageFontOfSize:11]];
    [[textField cell] setLineBreakMode:NSLineBreakByTruncatingMiddle];
    [textField setWantsLayer:YES];
    [[textField layer] setCornerRadius:4];
    [[self view] addSubview:textField];
    [self setTextField:textField];
}

- (void)setSelected:(BOOL)selected
{
    [super setSelected:selected];
    
    [[self textField] setDrawsBackground:selected];
    [[self textField] setBackgroundColor:[NSColor selectedContentBackgroundColor]];
    [[self textField] setTextColor:(selected ?
                                    [NSColor alternateSelectedControlTextColor] :
                                    [NSColor labelColor])];
}

@end

@implementation TemplateChooserViewController

- (id)init
{
    self = [super initWithNibName:@"TemplateChooserView" bundle:nil];
    
    if (self)
    {
        groups = [[NSMutableArray alloc] init];
        items = [[NSMutableDictionary alloc] init];
    }
    
    return self;
}

- (void)dealloc
{
    [groups release];
    [items release];
    
    [selectedGroup release];
    
    [super dealloc];
}

- (void)setDelegate:(id)theDelegate
{
    delegate = theDelegate;
}

- (void)reloadData
{
    NSString *group = [self selectedGroup];
    NSString *path = [self selectedItemPath];
    
    [self loadGroups];
    
    [fTableView reloadData];
    [self reloadItems];
    
    [self selectGroup:group andItemWithPath:path];
}

- (void)awakeFromNib
{
    [self loadGroups];
    
    tableCell = [[VerticallyCenteredTextFieldCell alloc] init];
    [tableCell setControlSize:NSControlSizeSmall];
    [tableCell setFont:[NSFont labelFontOfSize:[NSFont smallSystemFontSize]]];
    [tableCell setHorizontalInset:5];
    
    NSCollectionViewFlowLayout *layout;
    layout = [[[NSCollectionViewFlowLayout alloc] init] autorelease];
    [layout setItemSize:NSMakeSize(ITEM_WIDTH, ITEM_IMAGE_HEIGHT + ITEM_LABEL_HEIGHT)];
    [layout setMinimumInteritemSpacing:8];
    [layout setMinimumLineSpacing:8];
    [layout setSectionInset:NSEdgeInsetsMake(8, 8, 8, 8)];
    
    [fCollectionView setCollectionViewLayout:layout];
    [fCollectionView registerClass:[TemplateCollectionViewItem class]
             forItemWithIdentifier:ITEM_IDENTIFIER];
    [fCollectionView setSelectable:YES];
    [fCollectionView setAllowsEmptySelection:NO];
    [fCollectionView setAllowsMultipleSelection:NO];
    [fCollectionView setDelegate:self];
    [fCollectionView setDataSource:self];
    
    [fTableView setDelegate:self];
    [fTableView setDataSource:self];
}



- (BOOL)templatesAtPathValid:(NSString *)groupPath
{
    groupPath = [groupPath stringByExpandingTildeInPath];
    NSFileManager *fileManager = [NSFileManager defaultManager];
    BOOL isDirectory;
    if (![fileManager fileExistsAtPath:groupPath isDirectory:&isDirectory] ||
        !isDirectory)
        return NO;
    
    NSArray *subpaths = [fileManager contentsOfDirectoryAtPath:groupPath
                                                         error:nil];
    for (NSString *pathComponent in subpaths)
    {
        NSString *pathExtension = [[pathComponent pathExtension] lowercaseString];
        
        if (([pathExtension compare:EMULATION_PACKAGE_PATH_EXTENSION] == NSOrderedSame) ||
            ([pathExtension compare:EMULATION_FILE_PATH_EXTENSION] == NSOrderedSame))
            return YES;
    }
    
    return NO;
}

- (void)addTemplatesAtPath:(NSString *)thePath
                   toGroup:(NSString *)theGroup
{
    if (![items objectForKey:theGroup])
        [items setObject:[NSMutableArray array] forKey:theGroup];
    
    thePath = [thePath stringByExpandingTildeInPath];
    
    NSArray *pathContents = [[NSFileManager defaultManager]
                             contentsOfDirectoryAtPath:thePath
                             error:nil];
    for (NSString *filename in pathContents)
    {
        NSString *path = [thePath stringByAppendingPathComponent:filename];
        
        NSString *pathExtension = [[path pathExtension] lowercaseString];
        if (([pathExtension compare:EMULATION_PACKAGE_PATH_EXTENSION] != NSOrderedSame) &&
            ([pathExtension compare:EMULATION_FILE_PATH_EXTENSION] != NSOrderedSame))
            continue;
        
        TemplateChooserItem *item;
        item = [[[TemplateChooserItem alloc] initWithOEDocumentPath:path] autorelease];
        
        if (item)
            [[items objectForKey:theGroup] addObject:item];
    }
}

// The flow layout keeps the old item positions unless it is invalidated
- (void)reloadItems
{
    [fCollectionView reloadData];
    [[fCollectionView collectionViewLayout] invalidateLayout];
}

- (void)loadGroups
{
    NSString *templatesPath = [[[NSBundle mainBundle] resourcePath]
                               stringByAppendingPathComponent:@"templates"];
    
    [groups removeAllObjects];
    
    // Find templates
    NSFileManager *fileManager = [NSFileManager defaultManager];
    NSArray *subpaths = [fileManager contentsOfDirectoryAtPath:templatesPath
                                                         error:nil];
    for (NSString *pathComponent in subpaths)
    {
        NSString *groupPath = [templatesPath stringByAppendingPathComponent:pathComponent];
        if ([self templatesAtPathValid:groupPath])
            [groups addObject:pathComponent];
    }
    
    // Sort alphabetically
    [groups setArray:[groups sortedArrayUsingSelector:@selector(compare:)]];
    
    // Find user templates
    [items removeObjectForKey:NSLocalizedString(USER_TEMPLATES_GROUP,
                                                "Template Chooser.")];
    if ([self templatesAtPathValid:USER_TEMPLATES_FOLDER])
        [groups addObject:NSLocalizedString(USER_TEMPLATES_GROUP,
                                            "Template Chooser.")];
}

- (void)loadItems
{
    if ([items objectForKey:selectedGroup])
        return;
    
    NSString *group = NSLocalizedString(USER_TEMPLATES_GROUP,
                                        "Template Chooser.");
    if ([selectedGroup compare:group] != NSOrderedSame)
    {
        NSString *templatesPath = [[[NSBundle mainBundle] resourcePath]
                                   stringByAppendingPathComponent:@"templates"];
        NSString *groupPath = [templatesPath stringByAppendingPathComponent:selectedGroup];
        [self addTemplatesAtPath:groupPath
                         toGroup:selectedGroup];
    }
    else
        [self addTemplatesAtPath:USER_TEMPLATES_FOLDER
                            toGroup:group];
}



- (void)splitView:(NSSplitView *)sender
resizeSubviewsWithOldSize:(NSSize)oldSize
{
    NSArray *subviews = [sender subviews];
    
    NSSize newSize = [sender frame].size;
    CGFloat deltaWidth = newSize.width - oldSize.width;
    CGFloat deltaHeight = newSize.height - oldSize.height;
    
    for (int i = 0; i < [subviews count]; i++)
    {
        NSView *subview = [subviews objectAtIndex:i];
        NSRect frame = subview.frame;
        
        if ([sender isVertical])
        {
            frame.size.height += deltaHeight;
            if (i == 1)
                frame.size.width += deltaWidth;
        }
        else
        {
            frame.size.width += deltaWidth;
            if (i == 0)
            {
                frame.size.height += deltaHeight;
                if (frame.size.height < SPLIT_HORIZ_MIN)
                    frame.size.height = SPLIT_HORIZ_MIN;
            }
            else
            {
                frame.origin.y += deltaHeight;
                CGFloat maxHeight = (newSize.height - [sender dividerThickness] -
                                     SPLIT_HORIZ_MIN);
                if (frame.size.height >= maxHeight)
                {
                    frame.origin.y += frame.size.height - maxHeight;
                    frame.size.height = maxHeight;
                }
            }
        }
        
        [subview setFrame:frame];
    }
}

- (CGFloat)splitView:(NSSplitView *)splitView
constrainMinCoordinate:(CGFloat)proposedMin
         ofSubviewAt:(NSInteger)dividerIndex
{
    if ((splitView == fVerticalSplitView) && (dividerIndex == 0))
        return SPLIT_VERT_MIN;
    else if ((splitView = fHorizontalSplitView) && (dividerIndex == 0))
        return SPLIT_HORIZ_MIN;
    
    return proposedMin;
}

- (CGFloat)splitView:(NSSplitView *)splitView
constrainMaxCoordinate:(CGFloat)proposedMax
         ofSubviewAt:(NSInteger)dividerIndex
{
    if ((splitView == fVerticalSplitView) && (dividerIndex == 0))
        return SPLIT_VERT_MAX;
    
    return proposedMax;
}



- (NSInteger)numberOfRowsInTableView:(NSTableView *)aTableView
{
    return [groups count];
}

- (id)tableView:(NSTableView *)aTableView
objectValueForTableColumn:(NSTableColumn *)aTableColumn
            row:(NSInteger)rowIndex
{
    return [groups objectAtIndex:rowIndex];
}

- (void)tableViewSelectionDidChange:(NSNotification *)aNotification
{
    if (selectedGroup)
    {
        [selectedGroup release];
        selectedGroup = nil;
    }
    NSInteger rowIndex = [fTableView selectedRow];
    if (rowIndex != -1)
        selectedGroup = [[groups objectAtIndex:rowIndex] copy];
    
    [self reloadItems];
    [self selectItemAtIndex:0];
}

- (NSCell *)tableView:(NSTableView *)tableView
dataCellForTableColumn:(NSTableColumn *)tableColumn
                  row:(NSInteger)row
{
    return tableCell;
}



- (NSInteger)collectionView:(NSCollectionView *)collectionView
     numberOfItemsInSection:(NSInteger)section
{
    if (!selectedGroup)
        return 0;
    
    if (![items objectForKey:selectedGroup])
        [self loadItems];
    
    return [[items objectForKey:selectedGroup] count];
}

- (NSCollectionViewItem *)collectionView:(NSCollectionView *)collectionView
     itemForRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
    NSCollectionViewItem *viewItem;
    viewItem = [collectionView makeItemWithIdentifier:ITEM_IDENTIFIER
                                         forIndexPath:indexPath];
    
    TemplateChooserItem *item = [[items objectForKey:selectedGroup]
                                 objectAtIndex:[indexPath item]];
    [[viewItem imageView] setImage:[item image]];
    [[viewItem textField] setStringValue:([item title] ? [item title] : @"")];
    [(TemplateItemView *)[viewItem view] setDoubleClickTarget:(id <TemplateItemTarget>)self];
    
    return viewItem;
}

- (void)collectionView:(NSCollectionView *)collectionView
didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
    [self updateSelectedItem];
}

- (TemplateChooserItem *)selectedItem
{
    NSIndexPath *indexPath = [[fCollectionView selectionIndexPaths] anyObject];
    NSArray *groupItems = [items objectForKey:selectedGroup];
    if (!indexPath || ([indexPath item] >= [groupItems count]))
        return nil;
    
    return [groupItems objectAtIndex:[indexPath item]];
}

// Selecting from code does not notify the delegate
- (void)selectItemAtIndex:(NSInteger)index
{
    NSSet *indexPaths = [NSSet set];
    if (index < [fCollectionView numberOfItemsInSection:0])
        indexPaths = [NSSet setWithObject:
                      [NSIndexPath indexPathForItem:index inSection:0]];
    
    // Assigning replaces the selection, selectItemsAtIndexPaths: would add to it
    [fCollectionView setSelectionIndexPaths:indexPaths];
    [fCollectionView layoutSubtreeIfNeeded];
    [fCollectionView scrollToItemsAtIndexPaths:indexPaths
                                scrollPosition:NSCollectionViewScrollPositionNearestHorizontalEdge];
    
    [self updateSelectedItem];
}

- (void)updateSelectedItem
{
    TemplateChooserItem *item = [self selectedItem];
    NSString *label = [item title];
    NSString *description = [item description];
    
    [fSelectedItemLabelView setStringValue:(label ? label : @"")];
    [fSelectedItemImageView setImage:[item image]];
    [fSelectedItemDescriptionView setStringValue:(description ? description : @"")];
    
    if ([delegate respondsToSelector:@selector(templateChooserSelectionDidChange:)])
        [delegate templateChooserSelectionDidChange:self];
}

- (void)templateItemWasDoubleClicked
{
    if ([delegate respondsToSelector:@selector(templateChooserItemWasDoubleClicked:)])
        [delegate templateChooserItemWasDoubleClicked:self];
}



- (void)selectGroup:(NSString *)group
    andItemWithPath:(NSString *)path
{
    if (![groups count])
    {
        [fTableView selectRowIndexes:[NSIndexSet indexSet]
                byExtendingSelection:NO];
        
        [delegate templateChooserSelectionDidChange:self];
        return;
    }
    
    NSInteger rowIndex = 0;
    if ([groups containsObject:group])
        rowIndex = [groups indexOfObject:group];
    [fTableView selectRowIndexes:[NSIndexSet indexSetWithIndex:rowIndex]
            byExtendingSelection:NO];
    
    NSInteger itemIndex = 0;
    NSArray *groupItems = [items objectForKey:group];
    for (int i = 0; i < [groupItems count]; i++)
    {
        TemplateChooserItem *item = [groupItems objectAtIndex:i];
        if ([[item path] compare:path] == NSOrderedSame)
            itemIndex = i;
    }
    
    [self selectItemAtIndex:itemIndex];
}

- (NSString *)selectedGroup
{
    if (selectedGroup)
        return [[selectedGroup copy] autorelease];
    else
        return nil;
}

- (NSString *)selectedItemPath
{
    return [[[[self selectedItem] path] copy] autorelease];
}

@end
